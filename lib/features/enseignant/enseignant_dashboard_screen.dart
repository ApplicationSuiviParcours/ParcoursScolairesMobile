import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/app_drawer.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class EnseignantDashboardScreen extends StatelessWidget {
  const EnseignantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Accueil',
        tiroir: const AppDrawer(),
        menu: const Row(mainAxisSize: MainAxisSize.min, children: [BoutonNotifications(), BoutonProfil()]),
        charger: () => context.read<Api>().get('enseignant/dashboard'),
        contenu: (context, d, recharger) {
          final style = Theme.of(context).textTheme;
          final affectations = d['assignments'] as List;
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
            const Titre('Que voulez-vous faire ?'),
            Groupe([
              Raccourci(icone: Icons.how_to_reg_rounded, titre: "Faire l'appel", detail: 'Signaler les absents aux parents', onTap: () => aller('/enseignant/appel')),
              Raccourci(icone: Icons.assignment_rounded, titre: 'Évaluations et notes', detail: 'Créer une évaluation, saisir les notes', onTap: () => aller('/enseignant/evaluations')),
              Raccourci(icone: Icons.menu_book_rounded, titre: 'Mes cours', detail: 'Déposer un PDF pour vos classes', onTap: () => aller('/enseignant/cours')),
            ]),
            const Titre('Mes classes'),
            if (affectations.isEmpty)
              const Carte(child: Vide(Icons.school_outlined, 'Aucune classe ne vous est confiée cette année.', detail: "Contactez l'administration de l'école."))
            else
              Groupe([
                for (final a in affectations)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${a['classe_nom']}', style: style.titleSmall),
                          Text('${a['matiere_nom']}', style: style.bodySmall),
                        ]),
                      ),
                      Etiquette('${a['nb_eleves']} élève${a['nb_eleves'] > 1 ? 's' : ''}'),
                    ]),
                  ),
              ]),
          ];
        },
      );
}
