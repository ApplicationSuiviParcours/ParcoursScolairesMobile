import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/core/utils/ouvrir_pdf.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Bulletins de l'élève (ou d'un enfant), à ouvrir ou télécharger en PDF.
class BulletinsScreen extends StatefulWidget {
  final int? childId;
  final int? anneeScolaireId;
  const BulletinsScreen({super.key, this.childId, this.anneeScolaireId});

  @override
  State<BulletinsScreen> createState() => _BulletinsScreenState();
}

class _BulletinsScreenState extends State<BulletinsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    if (!mounted) return;
    await context.read<EleveProvider>().loadBulletins(childId: widget.childId, anneeScolaireId: widget.anneeScolaireId);
  }

  String _chemin(dynamic b) => widget.childId != null ? 'parent/eleve/${widget.childId}/bulletins/${b['id']}' : 'eleve/bulletins/${b['id']}';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EleveProvider>();
    final bulletins = provider.bulletins;
    final blocage = provider.blocageBulletins;
    final moyennes = [for (final b in bulletins) nombre(b['moyenne_generale'])].where((m) => m > 0).toList();
    final moyenne = moyennes.isEmpty ? null : moyennes.reduce((a, b) => a + b) / moyennes.length;

    Widget corps;
    if (provider.isLoading && bulletins.isEmpty) {
      corps = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null && bulletins.isEmpty) {
      corps = ListView(children: [Vide(Icons.cloud_off_rounded, provider.error!)]);
    } else {
      corps = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (blocage != null) Avis(blocage, icone: Icons.lock_outline_rounded),
          if (bulletins.isNotEmpty)
            Grille([
              CarteChiffre(accent: true, libelle: 'Bulletins', valeur: '${bulletins.length}', aide: 'Touchez-en un pour le détail'),
              CarteChiffre(libelle: 'Moyenne des bulletins', valeur: moyenne == null ? '—' : '${note(moyenne.toStringAsFixed(2))} / 20'),
            ]),
          const Titre('Tous les bulletins'),
          if (bulletins.isEmpty)
            const Carte(child: Vide(Icons.description_outlined, 'Aucun bulletin pour le moment', detail: 'Ils apparaissent ici dès que l’école les publie.'))
          else
            Groupe([for (final b in bulletins) _ligne(context, b)]),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.childId != null ? 'Bulletins' : 'Mes bulletins')),
      body: RefreshIndicator(onRefresh: _charger, child: corps),
    );
  }

  Widget _ligne(BuildContext context, dynamic b) {
    final theme = Theme.of(context);
    final rang = b['rang'], effectif = b['effectif_classe'];
    final details = [
      b['annee_scolaire']?['nom'],
      b['classe']?['nom_complet'] ?? b['classe']?['nom'],
      if (rang != null) '${rang == 1 ? '1er' : '${rang}e'}${effectif != null ? ' sur $effectif' : ''}',
    ].whereType<Object>().join(' · ');

    return InkWell(
      onTap: () => context.push(widget.childId != null ? '/parent/enfant/${widget.childId}/bulletins/${b['id']}' : '/eleve/bulletins/${b['id']}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Row(children: [
          const PastilleIcone(Icons.description_outlined, taille: 38),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${b['periode'] ?? 'Bulletin'}', style: theme.textTheme.titleSmall),
              if (details.isNotEmpty) Text(details, style: theme.textTheme.bodySmall),
            ]),
          ),
          const SizedBox(width: 8),
          Text.rich(TextSpan(children: [
            TextSpan(text: b['moyenne_generale'] == null ? '—' : note(b['moyenne_generale']), style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'Manrope', fontWeight: FontWeight.w700)),
            TextSpan(text: ' / 20', style: theme.textTheme.bodySmall),
          ])),
          IconButton(
            tooltip: 'Télécharger le PDF',
            icon: Icon(Icons.file_download_outlined, color: theme.colorScheme.primary),
            onPressed: () => ouvrirPdf(context, '${_chemin(b)}/pdf', 'bulletin-${b['periode'] ?? b['id']}'),
          ),
        ]),
      ),
    );
  }
}
