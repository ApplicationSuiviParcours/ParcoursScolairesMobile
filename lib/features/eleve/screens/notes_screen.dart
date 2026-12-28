import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';

/// Notes de l'élève (ou d'un enfant, pour le parent), filtrables par matière.
class NotesScreen extends StatefulWidget {
  final int? childId;
  final int? anneeScolaireId;
  const NotesScreen({super.key, this.childId, this.anneeScolaireId});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String? _matiere;

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    if (!mounted) return;
    await context.read<EleveProvider>().loadNotes(childId: widget.childId, anneeScolaireId: widget.anneeScolaireId);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EleveProvider>();
    final theme = Theme.of(context);
    final toutes = [...provider.notes]..sort((a, b) => '${b['evaluation']?['date_evaluation'] ?? ''}'.compareTo('${a['evaluation']?['date_evaluation'] ?? ''}'));
    final stats = provider.noteStats;
    final nbAnnee = (stats?['total_notes'] as num?)?.toInt() ?? 0;

    final matieres = {for (final n in toutes) '${n['evaluation']?['matiere']?['nom'] ?? 'Autre'}'}.toList()..sort();
    final notes = _matiere == null ? toutes : toutes.where((n) => '${n['evaluation']?['matiere']?['nom'] ?? 'Autre'}' == _matiere).toList();

    Widget corps;
    if (provider.isLoading && toutes.isEmpty) {
      corps = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null && toutes.isEmpty) {
      corps = ListView(children: [Vide(Icons.cloud_off_rounded, provider.error!)]);
    } else {
      corps = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Grille([
            CarteChiffre(
              accent: true,
              libelle: widget.anneeScolaireId == null ? "Moyenne de l'année" : 'Moyenne',
              valeur: nbAnnee > 0 ? '${note(stats?['moyenne_generale'])} / 20' : '—',
              aide: nbAnnee > 0 ? '$nbAnnee note${nbAnnee > 1 ? 's' : ''} comptée${nbAnnee > 1 ? 's' : ''}' : 'Pas encore de note cette année',
            ),
            CarteChiffre(libelle: 'Notes reçues', valeur: '${toutes.length}', aide: '${matieres.length} matière${matieres.length > 1 ? 's' : ''}'),
          ]),
          if (matieres.length > 1)
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final m in [null, ...matieres])
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                    child: ChoiceChip(label: Text(m ?? 'Toutes'), selected: _matiere == m, onSelected: (_) => setState(() => _matiere = m)),
                  ),
              ]),
            ),
          Titre(_matiere ?? 'Toutes mes notes', sousTitre: 'Les plus récentes en premier'),
          if (notes.isEmpty)
            const Carte(child: Vide(Icons.assignment_outlined, 'Pas encore de notes', detail: 'Vos résultats s’afficheront ici dès leur saisie.'))
          else
            Groupe([for (final n in notes) _ligne(theme, n)]),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mes notes')),
      body: RefreshIndicator(onRefresh: _charger, child: corps),
    );
  }

  Widget _ligne(ThemeData theme, dynamic n) {
    final evaluation = n['evaluation'] ?? const {};
    final coefficient = evaluation['coefficient'];
    final appreciation = '${n['appreciation'] ?? n['observation'] ?? ''}'.trim();
    final details = [
      if (evaluation['date_evaluation'] != null) dateCourte(evaluation['date_evaluation']),
      if (coefficient != null) 'coef. ${note(coefficient)}',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${evaluation['matiere']?['nom'] ?? 'Matière'}', style: theme.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text('${evaluation['nom'] ?? 'Évaluation'}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.75))),
            if (details.isNotEmpty) Text(details, style: theme.textTheme.bodySmall),
            if (appreciation.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 4), child: Text('« $appreciation »', style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic))),
          ]),
        ),
        const SizedBox(width: 12),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: note(n['note']), style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'Manrope', fontWeight: FontWeight.w700)),
            TextSpan(text: ' / ${note(n['bareme'] ?? 20)}', style: theme.textTheme.bodySmall),
          ]),
        ),
      ]),
    );
  }
}
