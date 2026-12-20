import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/shared/widgets/app_drawer.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class EnseignantDashboardScreen extends StatelessWidget {
  const EnseignantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Mon espace',
        tiroir: const AppDrawer(),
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
            Text('Bonjour ${d['enseignant']['prenom']}', style: style.headlineMedium),
            Text('Année ${d['annee']['nom']}', style: style.bodyMedium),
            const SizedBox(height: 16),
            IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _chiffre(context, '${stats['total_classes']}', 'Classes')),
              const SizedBox(width: 10),
              Expanded(child: _chiffre(context, '${stats['total_eleves']}', 'Élèves')),
              const SizedBox(width: 10),
              Expanded(child: _chiffre(context, '${stats['absences_du_jour']}', 'Absences du jour')),
            ])),
            if (sansNote > 0) Avis(sansNote > 1 ? '$sansNote évaluations passées attendent leurs notes.' : 'Une évaluation passée attend ses notes.'),
            const Titre('Que voulez-vous faire ?'),
            _action(context, Icons.how_to_reg_rounded, "Faire l'appel", 'Signaler les absents aux parents', rouge, () => aller('/enseignant/appel')),
            _action(context, Icons.assignment_rounded, 'Évaluations et notes', 'Créer une évaluation, saisir les notes', bleu, () => aller('/enseignant/evaluations')),
            _action(context, Icons.menu_book_rounded, 'Mes cours', 'Déposer un PDF pour vos classes', vert, () => aller('/enseignant/cours')),
            const Titre('Mes classes'),
            if (affectations.isEmpty) const Vide(Icons.school_rounded, "Aucune classe ne vous est confiée cette année. Contactez l'administration."),
            for (final a in affectations)
              Carte(
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${a['classe_nom']}', style: style.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                      Text('${a['matiere_nom']}', style: style.bodyMedium),
                    ]),
                  ),
                  Etiquette('${a['nb_eleves']} élève${a['nb_eleves'] > 1 ? 's' : ''}', bleu),
                ]),
              ),
          ];
        },
      );

  Widget _chiffre(BuildContext context, String valeur, String nom) => Carte(
        child: Column(children: [
          FittedBox(child: Text(valeur, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 24))),
          Text(nom, textAlign: TextAlign.center, maxLines: 2, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
        ]),
      );

  Widget _action(BuildContext context, IconData icone, String titre, String texte, Color couleur, VoidCallback aller) => Carte(
        onTap: aller,
        child: Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: couleur.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: Icon(icone, color: couleur)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              Text(texte, style: Theme.of(context).textTheme.bodyMedium),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        ]),
      );
}
