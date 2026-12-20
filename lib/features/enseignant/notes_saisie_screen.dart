import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Notes de toute la classe pour une évaluation.
class NotesSaisieScreen extends StatefulWidget {
  final int id;
  const NotesSaisieScreen({super.key, required this.id});

  @override
  State<NotesSaisieScreen> createState() => _NotesSaisieScreenState();
}

class _NotesSaisieScreenState extends State<NotesSaisieScreen> {
  final Map<int, TextEditingController> _champs = {};
  final Map<int, String> _enregistrees = {};

  Api get _api => context.read<Api>();
  Set<int> get _changes => {for (final c in _champs.entries) if (c.value.text.trim() != _enregistrees[c.key]) c.key};

  @override
  void dispose() {
    for (final c in _champs.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<Map<String, dynamic>> _charger() async {
    final d = await _api.get('enseignant/evaluations/${widget.id}');
    final modifies = _changes;

    for (final e in d['eleves'] as List) {
      final id = e['id'] as int;
      final valeur = e['note'] == null ? '' : note(e['note']);
      // Une note en cours de saisie n'est jamais écrasée par un rafraîchissement.
      if (!modifies.contains(id)) _champs.putIfAbsent(id, TextEditingController.new).text = valeur;
      _enregistrees[id] = valeur;
    }
    return d;
  }

  String? _erreur(String texte, double bareme) {
    if (texte.trim().isEmpty) return null;
    final n = double.tryParse(texte.trim().replaceFirst(',', '.'));
    return n == null || n < 0 || n > bareme ? '0 à ${note(bareme)}' : null;
  }

  Future<void> _enregistrer(double bareme, List eleves) async {
    final messages = ScaffoldMessenger.of(context);
    final changes = _changes;
    if (changes.any((id) => _erreur(_champs[id]!.text, bareme) != null)) return annoncer(messages, 'Corrigez les notes en rouge.', erreur: true);

    final effacees = changes.where((id) => _champs[id]!.text.trim().isEmpty).length;
    if (effacees > 0 && !await confirmer(context, 'Effacer des notes ?', effacees > 1 ? '$effacees notes déjà enregistrées seront effacées.' : 'Une note déjà enregistrée sera effacée.', 'Effacer')) return;

    final observations = {for (final e in eleves) e['id']: e['observation']};
    final textes = {for (final id in changes) id: _champs[id]!.text.trim()};
    try {
      final r = await _api.post('enseignant/notes/bulk', {
        'evaluation_id': widget.id,
        'notes': [
          for (final t in textes.entries) {'eleve_id': t.key, 'note': t.value.isEmpty ? null : double.parse(t.value.replaceFirst(',', '.')), 'observation': observations[t.key]},
        ],
      });
      annoncer(messages, '${r['message']}');
      if (mounted) setState(() => _enregistrees.addAll(textes));
    } on ApiException catch (e) {
      annoncer(messages, e.message, erreur: true);
    }
  }

  Future<void> _supprimer() async {
    final messages = ScaffoldMessenger.of(context);
    if (!await confirmer(context, "Supprimer l'évaluation ?", 'Cette action est définitive.', 'Supprimer')) return;
    try {
      annoncer(messages, '${(await _api.delete('enseignant/evaluations/${widget.id}'))['message']}');
      if (mounted) context.pop();
    } on ApiException catch (e) {
      annoncer(messages, e.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _changes.isEmpty,
        onPopInvokedWithResult: (parti, _) async {
          if (!parti && await confirmer(context, 'Quitter sans enregistrer ?', 'Les notes modifiées seront perdues.', 'Quitter') && context.mounted) {
            setState(() {
              for (final c in _champs.entries) {
                c.value.text = _enregistrees[c.key] ?? '';
              }
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.canPop() ? context.pop() : context.go('/enseignant');
            });
          }
        },
        child: PageChargee(titre: 'Notes', charger: _charger, contenu: _contenu),
      );

  List<Widget> _contenu(BuildContext context, Map<String, dynamic> d, Future<void> Function() recharger) {
    final e = d['data'] as Map, eleves = d['eleves'] as List;
    final bareme = nombre(e['bareme']);
    final style = Theme.of(context).textTheme;
    final changes = _changes.length;

    return [
      Carte(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${e['nom']}', style: style.titleLarge),
          Text('${e['classe']['nom']}, ${e['matiere']['nom']}', style: style.bodyMedium),
          Text('${dateCourte(e['date_evaluation'])} · ${e['periode']} · coef. ${note(e['coefficient'])}', style: style.bodyMedium),
          Wrap(children: [
            TextButton.icon(
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Modifier'),
              onPressed: () async {
                await context.push('/enseignant/evaluations/${widget.id}/modifier');
                if (context.mounted) await recharger();
              },
            ),
            if (_enregistrees.values.every((n) => n.isEmpty))
              TextButton.icon(style: TextButton.styleFrom(foregroundColor: rouge), icon: const Icon(Icons.delete_outline_rounded, size: 18), label: const Text('Supprimer'), onPressed: _supprimer),
          ]),
        ]),
      ),
      Titre('Notes sur ${note(bareme)}'),
      if (eleves.isEmpty) const Vide(Icons.people_outline_rounded, "Aucun élève n'est inscrit dans cette classe."),
      for (final (i, eleve) in eleves.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${eleve['nom']} ${eleve['prenom']}', style: style.bodyLarge),
                Text('${eleve['matricule'] ?? ''}', style: style.bodyMedium?.copyWith(fontSize: 12)),
              ]),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _champs[eleve['id']],
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: i == eleves.length - 1 ? TextInputAction.done : TextInputAction.next,
                decoration: InputDecoration(isDense: true, border: const OutlineInputBorder(), hintText: '-', errorText: _erreur(_champs[eleve['id']]!.text, bareme)),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ]),
        ),
      const SizedBox(height: 12),
      if (eleves.isNotEmpty)
        BoutonAction(
          icone: Icons.check_rounded,
          texte: changes == 0 ? 'Tout est enregistré' : 'Enregistrer $changes note${changes > 1 ? 's' : ''}',
          action: changes == 0 ? null : () => _enregistrer(bareme, eleves),
        ),
    ];
  }
}
