import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/core/utils/ouvrir_pdf.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';

/// Cours publiés pour la classe de l'élève, rangés par matière.
class CoursScreen extends StatefulWidget {
  final int? childId;
  const CoursScreen({super.key, this.childId});

  @override
  State<CoursScreen> createState() => _CoursScreenState();
}

class _CoursScreenState extends State<CoursScreen> {
  int? _matiere;
  String _recherche = '';

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Cours',
        charger: () => context.read<Api>().get(widget.childId == null ? 'eleve/cours' : 'parent/eleve/${widget.childId}/cours'),
        contenu: (context, d, _) {
          final tous = d['cours'] as List;
          if (tous.isEmpty) return const [Vide(Icons.menu_book_rounded, "Aucun cours n'est encore publié pour cette classe.")];

          final matieres = {for (final c in tous) c['matiere']['id'] as int: '${c['matiere']['nom']}'};
          final mot = _recherche.trim().toLowerCase();
          final cours = tous.where((c) =>
              (_matiere == null || c['matiere']['id'] == _matiere) &&
              (mot.isEmpty || '${c['titre']} ${c['chapitre']?['titre'] ?? ''} ${c['enseignant']}'.toLowerCase().contains(mot)));
          final groupes = <String, List>{};
          for (final c in cours) {
            groupes.putIfAbsent('${c['matiere']['nom']}', () => []).add(c);
          }

          return [
            TextField(
              decoration: const InputDecoration(hintText: 'Chercher un cours', prefixIcon: Icon(Icons.search_rounded), border: OutlineInputBorder(), isDense: true),
              onChanged: (v) => setState(() => _recherche = v),
            ),
            const SizedBox(height: 10),
            if (matieres.length > 1)
              Wrap(spacing: 8, children: [
                ChoiceChip(label: const Text('Toutes'), selected: _matiere == null, onSelected: (_) => setState(() => _matiere = null)),
                for (final m in matieres.entries) ChoiceChip(label: Text(m.value), selected: _matiere == m.key, onSelected: (_) => setState(() => _matiere = m.key)),
              ]),
            if (groupes.isEmpty) const Vide(Icons.search_off_rounded, 'Aucun cours ne correspond à votre recherche.'),
            for (final g in groupes.entries) ...[Titre(g.key), for (final c in g.value) _carte(context, c)],
          ];
        },
      );

  Widget _carte(BuildContext context, Map c) {
    final style = Theme.of(context).textTheme;
    final details = [if (c['chapitre'] != null) '${c['chapitre']['titre']}', if (c['periode'] != null) '${c['periode']}'].join(' · ');

    return Carte(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${c['titre']}', style: style.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        if (details.isNotEmpty) Text(details, style: style.bodyMedium),
        if ('${c['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${c['description']}', style: style.bodyMedium)),
        const SizedBox(height: 6),
        Text('${c['enseignant']}, le ${dateCourte(c['publie_le'])}', style: style.bodyMedium),
        Align(
          alignment: Alignment.centerRight,
          child: BoutonAction(discret: true, texte: 'Ouvrir (${taille(c['taille'])})', icone: Icons.picture_as_pdf_rounded, action: () => ouvrirPdf(context, 'cours/${c['id']}/fichier', '${c['fichier_nom']}')),
        ),
      ]),
    );
  }
}
