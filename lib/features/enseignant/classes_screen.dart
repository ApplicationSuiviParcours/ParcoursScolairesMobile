import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Classes confiées à l'enseignant cette année, avec les matières qu'il y enseigne.
class MesClassesScreen extends StatelessWidget {
  const MesClassesScreen({super.key});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Mes classes',
        charger: () => context.read<Api>().get('enseignant/dashboard'),
        contenu: (context, d, _) {
          final classes = <int, Map<String, dynamic>>{};
          for (final a in d['assignments'] as List) {
            classes.putIfAbsent(a['classe_id'] as int, () => {'nom': a['classe_nom'], 'eleves': a['nb_eleves'], 'matieres': <String>[]})['matieres'].add('${a['matiere_nom']}');
          }
          if (classes.isEmpty) return const [Vide(Icons.school_outlined, 'Aucune classe ne vous est confiée cette année.', detail: "Contactez l'administration de l'école.")];
          final theme = Theme.of(context);

          return [
            Titre('Année ${d['annee']['nom']}', sousTitre: '${classes.length} classe${classes.length > 1 ? 's' : ''}'),
            Groupe([
              for (final MapEntry(key: id, value: c) in classes.entries)
                InkWell(
                  onTap: () => context.push(Uri(path: '/enseignant/classes/$id', queryParameters: {'nom': '${c['nom']}'}).toString()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      const PastilleIcone(Icons.school_outlined, taille: 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${c['nom']}', style: theme.textTheme.titleSmall),
                          Text((c['matieres'] as List).join(', '), style: theme.textTheme.bodySmall),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      Etiquette('${c['eleves']} élève${c['eleves'] > 1 ? 's' : ''}', gris),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
                    ]),
                  ),
                ),
            ]),
          ];
        },
      );
}

/// Liste des élèves d'une classe de l'enseignant.
class ElevesClasseScreen extends StatelessWidget {
  final int classeId;
  final String? nom;
  const ElevesClasseScreen({super.key, required this.classeId, this.nom});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: nom ?? 'Classe',
        charger: () => context.read<Api>().get('enseignant/classes/$classeId/eleves'),
        contenu: (context, d, _) {
          final eleves = d['eleves'] as List;
          if (eleves.isEmpty) return const [Vide(Icons.groups_outlined, "Aucun élève n'est encore inscrit dans cette classe.")];
          final theme = Theme.of(context);

          return [
            Titre('${eleves.length} élève${eleves.length > 1 ? 's' : ''}'),
            Groupe([
              for (final e in eleves)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(children: [
                    Avatar(nom: '${e['prenom'] ?? ''} ${e['nom'] ?? ''}', rayon: 18),
                    const SizedBox(width: 12),
                    Expanded(child: Text('${e['nom'] ?? ''} ${e['prenom'] ?? ''}', style: theme.textTheme.titleSmall)),
                    if (e['matricule'] != null) Text('${e['matricule']}', style: theme.textTheme.bodySmall),
                  ]),
                ),
            ]),
          ];
        },
      );
}

/// Absences que l'enseignant a signalées, les plus récentes d'abord, rangées par jour.
class AbsencesSignaleesScreen extends StatelessWidget {
  const AbsencesSignaleesScreen({super.key});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Absences signalées',
        charger: () => context.read<Api>().get('enseignant/absences'),
        contenu: (context, d, _) {
          final absences = d['data'] as List;
          if (absences.isEmpty) return const [Vide(Icons.event_available_outlined, "Vous n'avez signalé aucune absence.", detail: "Elles apparaissent ici après chaque appel.")];
          final theme = Theme.of(context);
          final total = (d['meta'] as Map?)?['total'] as int? ?? absences.length;
          final parJour = <String, List>{};
          for (final a in absences) {
            parJour.putIfAbsent('${a['date_absence']}', () => []).add(a);
          }

          return [
            if (total > absences.length) Avis('Voici les ${absences.length} plus récentes sur $total.', couleur: gris, icone: Icons.info_outline_rounded),
            for (final MapEntry(key: jour, value: liste) in parJour.entries) ...[
              Titre(dateCourte(jour)),
              Groupe([
                for (final a in liste)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${a['eleve']?['nom'] ?? ''} ${a['eleve']?['prenom'] ?? ''}', style: theme.textTheme.titleSmall),
                          Text(
                            [a['matiere']?['nom'], if (a['heure_debut'] != null) '${a['heure_debut']}${a['heure_fin'] != null ? ' – ${a['heure_fin']}' : ''}'].whereType<Object>().join(' · '),
                            style: theme.textTheme.bodySmall,
                          ),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      a['justifiee'] == true ? const Etiquette('Justifiée', vert) : const Etiquette('À justifier', orange),
                    ]),
                  ),
              ]),
            ],
          ];
        },
      );
}
