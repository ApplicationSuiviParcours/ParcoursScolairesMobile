import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/core/utils/ouvrir_pdf.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';

/// Détail d'un bulletin : moyenne, rang, appréciation et moyenne de chaque matière.
class BulletinDetailScreen extends StatelessWidget {
  final int bulletinId;
  final int? childId;

  const BulletinDetailScreen({super.key, required this.bulletinId, this.childId});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Bulletin',
        charger: () => context.read<EleveProvider>().getBulletinDetail(bulletinId, childId: childId),
        contenu: (context, b, _) {
          final theme = Theme.of(context);
          final notes = (b['notes'] as List?) ?? const [];
          final rang = b['rang'], effectif = b['effectif_classe'];
          final appreciation = '${b['appreciation'] ?? ''}'.trim();
          final chemin = childId != null ? 'parent/eleve/$childId/bulletins/$bulletinId/pdf' : 'eleve/bulletins/$bulletinId/pdf';

          return [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${b['periode'] ?? 'Bulletin'}', style: theme.textTheme.headlineMedium),
                Text([b['classe']?['nom'], b['annee_scolaire']?['nom']].whereType<Object>().join(' · '), style: theme.textTheme.bodyMedium),
              ]),
            ),
            Grille([
              CarteChiffre(
                accent: true,
                libelle: 'Moyenne générale',
                valeur: b['moyenne_generale'] == null ? '—' : '${note(b['moyenne_generale'])} / 20',
                aide: b['moyenne_classe'] != null ? 'Classe : ${note(b['moyenne_classe'])} / 20' : null,
              ),
              CarteChiffre(libelle: 'Rang', valeur: rang == null ? '—' : (rang == 1 ? '1er' : '${rang}e'), aide: effectif != null ? 'sur $effectif élèves' : null),
            ]),
            if (appreciation.isNotEmpty && appreciation != 'null')
              Carte(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Appréciation du conseil de classe', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 6),
                  Text(appreciation, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15, height: 1.4)),
                ]),
              ),
            const Titre('Moyennes par matière'),
            if (notes.isEmpty)
              const Carte(child: Vide(Icons.assignment_outlined, 'Aucune note détaillée'))
            else
              Groupe([
                for (final n in notes)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${n['matiere_nom'] ?? n['nom'] ?? 'Matière'}', style: theme.textTheme.titleSmall),
                          Text(
                            [
                              if (n['coefficient'] != null) 'coef. ${note(n['coefficient'])}',
                              if (n['appreciation'] != null) '${n['appreciation']}',
                            ].join(' · '),
                            style: theme.textTheme.bodySmall,
                          ),
                        ]),
                      ),
                      Text.rich(TextSpan(children: [
                        TextSpan(text: n['note'] == null ? '—' : note(n['note']), style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'Manrope', fontWeight: FontWeight.w700)),
                        TextSpan(text: ' / 20', style: theme.textTheme.bodySmall),
                      ])),
                    ]),
                  ),
              ]),
            const SizedBox(height: 8),
            BoutonAction(texte: 'Télécharger le bulletin (PDF)', icone: Icons.file_download_outlined, action: () => ouvrirPdf(context, chemin, 'bulletin-${b['periode'] ?? bulletinId}')),
          ];
        },
      );
}
