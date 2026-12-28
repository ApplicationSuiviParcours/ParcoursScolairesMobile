import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:gestparc/shared/widgets/tableau_de_bord.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class EnseignantDashboardScreen extends StatelessWidget {
  const EnseignantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Accueil',
        menu: const Row(mainAxisSize: MainAxisSize.min, children: [BoutonNotifications(), BoutonProfil()]),
        charger: () => context.read<Api>().get('enseignant/dashboard'),
        contenu: (context, d, recharger) {
          final stats = d['stats'] as Map;
          final sansNote = stats['evaluations_sans_note'] as int;

          Future<void> aller(String route) async {
            await context.push(route);
            if (context.mounted) await recharger();
          }

          return [
            Salutation(prenom: '${d['enseignant']['prenom']}', texte: 'Année scolaire ${d['annee']['nom']}'),
            IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: CarteChiffre(libelle: 'Classes', valeur: '${stats['total_classes']}', accent: true)),
              const SizedBox(width: 10),
              Expanded(child: CarteChiffre(libelle: 'Élèves', valeur: '${stats['total_eleves']}')),
              const SizedBox(width: 10),
              Expanded(child: CarteChiffre(libelle: 'Absents du jour', valeur: '${stats['absences_du_jour']}')),
            ])),
            const SizedBox(height: 12),
            if (sansNote > 0) Avis(sansNote > 1 ? '$sansNote évaluations passées attendent leurs notes.' : 'Une évaluation passée attend ses notes.'),
            const Titre('Tableau de bord'),
            Grille(colonnes: 3, [
              Tuile(icone: Icons.how_to_reg_outlined, texte: "Faire l'appel", route: '/enseignant/appel', onTap: () => aller('/enseignant/appel')),
              Tuile(icone: Icons.assignment_outlined, texte: 'Évaluations et notes', route: '/enseignant/evaluations', onTap: () => aller('/enseignant/evaluations')),
              Tuile(icone: Icons.menu_book_outlined, texte: 'Mes cours', route: '/enseignant/cours', onTap: () => aller('/enseignant/cours')),
              const Tuile(icone: Icons.calendar_view_week_outlined, texte: 'Emploi du temps', route: '/enseignant/emploi'),
              const Tuile(icone: Icons.school_outlined, texte: 'Mes classes', route: '/enseignant/classes'),
              Tuile(icone: Icons.event_busy_outlined, texte: 'Absences signalées', route: '/enseignant/absences', onTap: () => aller('/enseignant/absences')),
            ]),
          ];
        },
      );
}
