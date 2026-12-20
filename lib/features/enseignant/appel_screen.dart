import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Appel du jour : on coche seulement les absents.
class AppelScreen extends StatefulWidget {
  const AppelScreen({super.key});

  @override
  State<AppelScreen> createState() => _AppelScreenState();
}

class _AppelScreenState extends State<AppelScreen> {
  int? _affectation;
  final Set<int> _absents = {};
  late TimeOfDay _debut = TimeOfDay(hour: TimeOfDay.now().hour.clamp(0, 22), minute: 0);
  late TimeOfDay _fin = TimeOfDay(hour: _debut.hour + 1, minute: 0);

  Api get _api => context.read<Api>();

  Future<Map<String, dynamic>> _charger() async {
    final bord = await _api.get('enseignant/dashboard');
    final affectations = bord['assignments'] as List;
    if (affectations.isEmpty) return {'affectations': affectations, 'eleves': const []};

    final choisie = affectations.firstWhere((a) => a['matiere_classe_id'] == _affectation, orElse: () => affectations.first);
    _affectation = choisie['matiere_classe_id'];
    final reponses = await Future.wait([
      _api.get('enseignant/classes/${choisie['classe_id']}/eleves'),
      _api.get('enseignant/absences', {'classe_id': choisie['classe_id'], 'matiere_id': choisie['matiere_id'], 'date': dateApi(DateTime.now())}),
    ]);

    return {'affectations': affectations, 'choisie': choisie, 'eleves': reponses[0]['eleves'], 'deja': reponses[1]['data']};
  }

  Future<void> _heure(bool debut) async {
    final h = await showTimePicker(
        context: context,
        initialTime: debut ? _debut : _fin,
        builder: (c, enfant) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: enfant!));
    if (h == null) return;
    setState(() {
      if (debut) {
        _debut = h;
        if (_fin.compareTo(_debut) <= 0) _fin = TimeOfDay(hour: h.hour < 23 ? h.hour + 1 : 23, minute: h.hour < 23 ? h.minute : 59);
      } else {
        _fin = h;
      }
    });
  }

  Future<void> _enregistrer(Map choisie, Future<void> Function() recharger) async {
    final messages = ScaffoldMessenger.of(context);
    if (_fin.compareTo(_debut) <= 0) return annoncer(messages, "L'heure de fin doit être après l'heure de début.", erreur: true);

    try {
      final r = await _api.post('enseignant/absences/bulk', {
        'matiere_id': choisie['matiere_id'],
        'date_absence': dateApi(DateTime.now()),
        'heure_debut': heureApi(_debut.hour, _debut.minute),
        'heure_fin': heureApi(_fin.hour, _fin.minute),
        'absences': [for (final id in _absents) {'eleve_id': id}],
      });
      _absents.clear();
      annoncer(messages, '${r['message']}');
      await recharger();
    } on ApiException catch (e) {
      annoncer(messages, e.message, erreur: true);
    }
  }

  Future<void> _retirer(Map absence, Future<void> Function() recharger) async {
    final messages = ScaffoldMessenger.of(context);
    if (!await confirmer(context, "Retirer l'absence ?", '${absence['eleve']['prenom']} ${absence['eleve']['nom']} ne sera plus compté absent.', 'Retirer')) return;

    try {
      annoncer(messages, '${(await _api.delete('enseignant/absences/${absence['id']}'))['message']}');
      await recharger();
    } on ApiException catch (e) {
      annoncer(messages, e.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _absents.isEmpty,
        onPopInvokedWithResult: (parti, _) async {
          if (!parti && await confirmer(context, "Quitter l'appel ?", "Les absents cochés n'ont pas été enregistrés.", 'Quitter') && context.mounted) {
            setState(_absents.clear);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.canPop() ? context.pop() : context.go('/enseignant');
            });
          }
        },
        child: PageChargee(titre: "Faire l'appel", charger: _charger, contenu: _contenu),
      );

  List<Widget> _contenu(BuildContext context, Map<String, dynamic> d, Future<void> Function() recharger) {
    final affectations = d['affectations'] as List, eleves = d['eleves'] as List;
    if (affectations.isEmpty) return const [Vide(Icons.school_rounded, "Aucune classe ne vous est confiée cette année. Contactez l'administration.")];

    final deja = d['deja'] as List;
    final style = Theme.of(context).textTheme;

    return [
      DropdownButtonFormField<int>(
        isExpanded: true,
        initialValue: d['choisie']['matiere_classe_id'],
        decoration: InputDecoration(labelText: 'Classe et matière, le ${dateCourte(DateTime.now())}', border: const OutlineInputBorder()),
        items: [for (final a in affectations) DropdownMenuItem(value: a['matiere_classe_id'] as int, child: Text('${a['classe_nom']}, ${a['matiere_nom']}', overflow: TextOverflow.ellipsis))],
        onChanged: (id) {
          setState(() {
            _affectation = id;
            _absents.clear();
          });
          recharger();
        },
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () => _heure(true), child: Text('De ${heureApi(_debut.hour, _debut.minute)}'))),
        const SizedBox(width: 12),
        Expanded(child: OutlinedButton(onPressed: () => _heure(false), child: Text('À ${heureApi(_fin.hour, _fin.minute)}'))),
      ]),
      const Titre('Cochez les absents'),
      if (eleves.isEmpty) const Vide(Icons.people_outline_rounded, "Aucun élève n'est inscrit dans cette classe."),
      if (eleves.isNotEmpty)
        Carte(
          child: Column(children: [
            for (final e in eleves)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: rouge,
                value: _absents.contains(e['id']),
                title: Text('${e['nom']} ${e['prenom']}', style: style.bodyLarge),
                subtitle: Text('${e['matricule'] ?? ''}', style: style.bodyMedium),
                onChanged: (v) => setState(() => v! ? _absents.add(e['id']) : _absents.remove(e['id'])),
              ),
          ]),
        ),
      if (eleves.isNotEmpty)
        BoutonAction(
          icone: Icons.check_rounded,
          texte: _absents.isEmpty ? 'Cochez les absents' : 'Enregistrer ${_absents.length} absent${_absents.length > 1 ? 's' : ''}',
          action: _absents.isEmpty ? null : () => _enregistrer(d['choisie'], recharger),
        ),
      if (deja.isNotEmpty) const Titre("Déjà signalés aujourd'hui"),
      for (final a in deja)
        Carte(
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${a['eleve']['nom']} ${a['eleve']['prenom']}', style: style.bodyLarge),
                Text('De ${a['heure_debut']} à ${a['heure_fin']}${a['justifiee'] == true ? ', justifiée' : ''}', style: style.bodyMedium),
              ]),
            ),
            IconButton(tooltip: "Retirer l'absence", icon: const Icon(Icons.delete_outline_rounded, color: rouge), onPressed: () => _retirer(a, recharger)),
          ]),
        ),
    ];
  }
}
