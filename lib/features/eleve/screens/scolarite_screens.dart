import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';

/// Chemin de l'API : l'élève lit les siens, le parent ceux de l'enfant choisi.
String _chemin(int? childId, String fin) => childId == null ? 'eleve/$fin' : 'parent/eleve/$childId/$fin';

String _coef(Object? c) => 'Coef. ${note(c ?? 1)}';

/// Matières de la classe, avec leur coefficient et leurs enseignants.
class MatieresScreen extends StatelessWidget {
  final int? childId;
  const MatieresScreen({super.key, this.childId});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Matières',
        charger: () => context.read<Api>().get(_chemin(childId, 'matieres')),
        contenu: (context, d, _) {
          final matieres = d['matieres'] as List;
          if (matieres.isEmpty) return const [Vide(Icons.auto_stories_outlined, "Les matières de la classe ne sont pas encore enregistrées.")];
          final theme = Theme.of(context);

          return [
            if (d['classe'] != null) Titre('Classe ${d['classe']}', sousTitre: '${matieres.length} matière${matieres.length > 1 ? 's' : ''}'),
            Groupe([
              for (final m in matieres)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    const PastilleIcone(Icons.auto_stories_outlined, taille: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${m['nom']}', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          (m['enseignants'] as List).isEmpty ? 'Enseignant pas encore désigné' : (m['enseignants'] as List).map((e) => e['nom']).join(', '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Etiquette(_coef(m['coefficient'])),
                  ]),
                ),
            ]),
          ];
        },
      );
}

/// Les enseignants de la classe et ce que chacun enseigne.
class EnseignantsScreen extends StatelessWidget {
  final int? childId;
  const EnseignantsScreen({super.key, this.childId});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Enseignants',
        charger: () => context.read<Api>().get(_chemin(childId, 'matieres')),
        contenu: (context, d, _) {
          final parEnseignant = <int, Map<String, dynamic>>{};
          for (final m in d['matieres'] as List) {
            for (final e in m['enseignants'] as List) {
              parEnseignant.putIfAbsent(e['id'] as int, () => {'nom': e['nom'], 'matieres': <String>[]})['matieres'].add('${m['nom']}');
            }
          }
          if (parEnseignant.isEmpty) return const [Vide(Icons.groups_outlined, "Les enseignants de la classe ne sont pas encore désignés.")];
          final theme = Theme.of(context);
          final liste = parEnseignant.values.toList()..sort((a, b) => '${a['nom']}'.compareTo('${b['nom']}'));

          return [
            if (d['classe'] != null) Titre('Classe ${d['classe']}', sousTitre: '${liste.length} enseignant${liste.length > 1 ? 's' : ''}'),
            Groupe([
              for (final e in liste)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    Avatar(nom: '${e['nom']}', rayon: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${e['nom']}', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text((e['matieres'] as List).join(', '), style: theme.textTheme.bodySmall),
                      ]),
                    ),
                  ]),
                ),
            ]),
          ];
        },
      );
}

/// Examens de la classe : ceux à venir et les résultats déjà notés.
class ExamensScreen extends StatefulWidget {
  final int? childId;
  final bool resultats;
  const ExamensScreen({super.key, this.childId, this.resultats = false});

  @override
  State<ExamensScreen> createState() => _ExamensScreenState();
}

class _ExamensScreenState extends State<ExamensScreen> {
  late bool _resultats = widget.resultats;

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Examens',
        charger: () => context.read<Api>().get(_chemin(widget.childId, 'examens')),
        contenu: (context, d, _) {
          final aVenir = d['a_venir'] as List, resultats = d['resultats'] as List;
          final theme = Theme.of(context);

          return [
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text('Calendrier (${aVenir.length})')),
                  ButtonSegment(value: true, label: Text('Résultats (${resultats.length})')),
                ],
                selected: {_resultats},
                onSelectionChanged: (s) => setState(() => _resultats = s.first),
              ),
            ),
            if (!_resultats) ...[
              if (aVenir.isEmpty) const Vide(Icons.event_available_outlined, 'Aucun examen prévu pour le moment.', detail: 'Les examens apparaissent ici dès que les enseignants les programment.'),
              for (final e in aVenir)
                Carte(
                  child: Row(children: [
                    _Date('${e['date']}'),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${e['matiere'] ?? ''}', style: theme.textTheme.titleSmall),
                        Text('${e['nom']}', style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 4, children: [
                          if (e['periode'] != null) Etiquette('${e['periode']}', gris),
                          Etiquette(_coef(e['coefficient']), gris),
                          Etiquette('Sur ${note(e['bareme'])}', gris),
                        ]),
                      ]),
                    ),
                  ]),
                ),
            ],
            if (_resultats) ...[
              if (resultats.isEmpty) Vide(Icons.emoji_events_outlined, d['annee'] != null ? "Aucun résultat d'examen en ${d['annee']}." : "Aucun résultat d'examen pour le moment."),
              if (resultats.isNotEmpty)
                Groupe([
                  for (final r in resultats)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${r['matiere'] ?? ''}', style: theme.textTheme.titleSmall),
                            Text('${r['nom']} · ${dateCourte(r['date'])}', style: theme.textTheme.bodySmall),
                            if ('${r['appreciation'] ?? ''}'.isNotEmpty) Text('${r['appreciation']}', style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
                          ]),
                        ),
                        const SizedBox(width: 12),
                        Etiquette('${note(r['note'])} / ${note(r['bareme'])}', nombre(r['note_sur_20']) >= 10 ? vert : rouge),
                      ]),
                    ),
                ]),
            ],
          ];
        },
      );
}

/// Pavé de date : jour et mois abrégé.
class _Date extends StatelessWidget {
  final String date;
  const _Date(this.date);

  static const _mois = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = DateTime.tryParse(date);
    final c = theme.colorScheme.primary;

    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: c.withValues(alpha: theme.brightness == Brightness.dark ? 0.16 : 0.1), borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text(d == null ? '—' : '${d.day}', style: theme.textTheme.titleLarge?.copyWith(color: c, height: 1.1)),
        Text(d == null ? '' : _mois[d.month - 1], style: theme.textTheme.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// Programme de l'année : les chapitres de chaque matière, tels que les enseignants les ont prévus.
class ProgrammeScreen extends StatelessWidget {
  final int? childId;
  const ProgrammeScreen({super.key, this.childId});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Programme',
        charger: () => context.read<Api>().get(_chemin(childId, 'programme')),
        contenu: (context, d, _) {
          final matieres = d['matieres'] as List;
          if (matieres.isEmpty) {
            return const [Vide(Icons.format_list_numbered_rounded, "Le programme n'est pas encore publié.", detail: 'Il apparaît ici quand les enseignants organisent leurs cours en chapitres.')];
          }
          final theme = Theme.of(context);

          return [
            for (final m in matieres) ...[
              Titre('${m['nom']}'),
              Groupe([
                for (final (i, c) in (m['chapitres'] as List).indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      SizedBox(width: 28, child: Text('${i + 1}.', style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary))),
                      Expanded(child: Text('${c['titre']}', style: theme.textTheme.bodyLarge)),
                      const SizedBox(width: 8),
                      Etiquette(c['cours'] == 0 ? 'À venir' : '${c['cours']} cours', c['cours'] == 0 ? gris : vert),
                    ]),
                  ),
              ]),
            ],
          ];
        },
      );
}
