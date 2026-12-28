import 'package:flutter/material.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';

/// Les 12 rubriques de la scolarité, en tuiles : pour l'élève (base `/eleve`)
/// ou pour un enfant du parent (base `/parent/enfant/<id>`).
class TableauDeBord extends StatelessWidget {
  final String base;
  final bool parent;

  /// Absences encore à justifier : affichées en pastille sur la tuile.
  final int aJustifier;

  const TableauDeBord({super.key, required this.base, this.parent = false, this.aJustifier = 0});

  @override
  Widget build(BuildContext context) {
    String mes(String texte) => parent ? texte : 'Mes ${texte.toLowerCase()}';

    final tuiles = [
      Tuile(icone: Icons.timeline_rounded, texte: 'Parcours', route: '$base/parcours'),
      Tuile(icone: Icons.auto_stories_outlined, texte: 'Matières', route: '$base/matieres'),
      Tuile(icone: Icons.groups_outlined, texte: 'Enseignants', route: '$base/enseignants'),
      Tuile(icone: Icons.calendar_view_week_outlined, texte: 'Emploi du temps', route: '$base/emploi'),
      Tuile(icone: Icons.event_busy_outlined, texte: mes('Absences'), route: '$base/absences', pastille: aJustifier),
      Tuile(icone: Icons.account_balance_wallet_outlined, texte: 'Situation financière', route: '$base/paiements'),
      Tuile(icone: Icons.event_note_outlined, texte: 'Calendrier des examens', route: '$base/examens'),
      Tuile(icone: Icons.emoji_events_outlined, texte: 'Résultats des examens', route: '$base/examens?onglet=resultats'),
      Tuile(icone: Icons.menu_book_outlined, texte: 'Documents de cours', route: '$base/cours'),
      Tuile(icone: Icons.format_list_numbered_rounded, texte: 'Programme', route: '$base/programme'),
      Tuile(icone: Icons.description_outlined, texte: mes('Bulletins'), route: '$base/bulletins'),
      Tuile(icone: Icons.assignment_outlined, texte: mes('Notes'), route: '$base/notes'),
    ];

    return Grille(tuiles, colonnes: 3);
  }
}

/// Une rubrique : icône teintée et nom, avec un nombre en pastille si besoin.
class Tuile extends StatelessWidget {
  final IconData icone;
  final String texte;
  final String route;
  final int pastille;

  /// Remplace l'ouverture simple de la route (par exemple pour recharger au retour).
  final VoidCallback? onTap;
  const Tuile({super.key, required this.icone, required this.texte, required this.route, this.pastille = 0, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: theme.colorScheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Badge(
              isLabelVisible: pastille > 0,
              label: Text(pastille > 9 ? '9+' : '$pastille'),
              backgroundColor: rouge,
              child: PastilleIcone(icone, taille: 42),
            ),
            const SizedBox(height: 8),
            Text(texte, textAlign: TextAlign.center, style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.25)),
          ]),
        ),
      ),
    );
  }
}
