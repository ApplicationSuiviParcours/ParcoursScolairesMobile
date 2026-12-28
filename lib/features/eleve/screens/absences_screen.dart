import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';

/// Absences de l'élève (ou d'un enfant : le parent peut alors les justifier).
class AbsencesScreen extends StatefulWidget {
  final int? childId;
  final int? anneeScolaireId;
  const AbsencesScreen({super.key, this.childId, this.anneeScolaireId});

  @override
  State<AbsencesScreen> createState() => _AbsencesScreenState();
}

class _AbsencesScreenState extends State<AbsencesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    if (!mounted) return;
    await context.read<EleveProvider>().loadAbsences(childId: widget.childId, anneeScolaireId: widget.anneeScolaireId);
  }

  static bool _justifiee(dynamic a) => const [true, 1, '1', 'true'].contains(a?['justifiee']);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EleveProvider>();
    final absences = [...provider.absences]..sort((a, b) => '${b['date_absence'] ?? ''}'.compareTo('${a['date_absence'] ?? ''}'));
    final aJustifier = absences.where((a) => !_justifiee(a)).length;

    Widget corps;
    if (provider.isLoading && absences.isEmpty) {
      corps = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null && absences.isEmpty) {
      corps = ListView(children: [Vide(Icons.cloud_off_rounded, provider.error!)]);
    } else {
      corps = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Grille([
            CarteChiffre(accent: true, libelle: 'Absences', valeur: '${absences.length}', aide: absences.isEmpty ? 'Aucune absence' : null),
            CarteChiffre(
              libelle: 'À justifier',
              valeur: '$aJustifier',
              aide: aJustifier > 0 ? (widget.childId != null ? 'Touchez « Justifier »' : 'Vos parents peuvent les justifier') : 'Tout est en règle',
              ton: aJustifier > 0 ? orange : vert,
            ),
          ]),
          const Titre('Liste des absences', sousTitre: 'Les plus récentes en premier'),
          if (absences.isEmpty)
            const Carte(child: Vide(Icons.event_available_outlined, 'Aucune absence', detail: 'Présent à tous les cours.'))
          else
            Groupe([for (final a in absences) _ligne(context, a)]),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.childId != null ? 'Absences' : 'Mes absences')),
      body: RefreshIndicator(onRefresh: _charger, child: corps),
    );
  }

  Widget _ligne(BuildContext context, dynamic a) {
    final theme = Theme.of(context);
    final justifiee = _justifiee(a);
    final debut = '${a['heure_debut'] ?? ''}', fin = '${a['heure_fin'] ?? ''}';
    final heures = debut.isEmpty || debut == 'null' ? 'Journée' : (fin.isEmpty || fin == 'null' ? 'À partir de ${debut.substring(0, 5)}' : '${debut.substring(0, 5)} – ${fin.substring(0, 5)}');
    final motif = '${a['motif'] ?? ''}'.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(dateCourte(a['date_absence']), style: theme.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text([a['matiere']?['nom'], heures].whereType<Object>().where((t) => '$t'.isNotEmpty).join(' · '), style: theme.textTheme.bodySmall),
            if (motif.isNotEmpty && motif != 'null') Padding(padding: const EdgeInsets.only(top: 2), child: Text('Motif : $motif', style: theme.textTheme.bodySmall)),
          ]),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Etiquette(justifiee ? 'Justifiée' : 'À justifier', justifiee ? vert : orange),
          if (!justifiee && widget.childId != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 14), textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                onPressed: () => _justifier(context, a['id']),
                child: const Text('Justifier'),
              ),
            ),
        ]),
      ]),
    );
  }

  void _justifier(BuildContext context, int absenceId) {
    final motif = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text("Justifier l'absence"),
        content: TextField(controller: motif, maxLines: 3, autofocus: true, decoration: const InputDecoration(hintText: 'Motif (maladie, rendez-vous…)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogue), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
            onPressed: () async {
              if (motif.text.trim().isEmpty) return;
              Navigator.pop(dialogue);
              final messages = ScaffoldMessenger.of(context);
              try {
                await context.read<EleveProvider>().justifyAbsence(absenceId, motif.text.trim(), childId: widget.childId);
                annoncer(messages, 'Absence justifiée.');
              } catch (e) {
                annoncer(messages, 'La justification n’a pas pu être envoyée. Réessayez.', erreur: true);
              }
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }
}
