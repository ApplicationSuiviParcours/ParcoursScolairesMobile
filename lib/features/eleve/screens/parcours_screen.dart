import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/core/utils/ouvrir_pdf.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Parcours scolaire année par année : décision de l'école, moyennes par période, années faites ailleurs.
class ParcoursScreen extends StatefulWidget {
  final int? childId;
  const ParcoursScreen({super.key, this.childId});

  @override
  State<ParcoursScreen> createState() => _ParcoursScreenState();
}

class _ParcoursScreenState extends State<ParcoursScreen> {
  String get _cheminParcours => widget.childId != null ? 'parent/eleve/${widget.childId}/parcours' : 'eleve/parcours';
  String get _base => widget.childId != null ? '/parent/enfant/${widget.childId}' : '/eleve';

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    if (!mounted) return;
    await context.read<EleveProvider>().loadParcours(childId: widget.childId);
  }

  static String _vingt(double v) => '${note(v)}/20';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EleveProvider>();
    final parcours = provider.parcours;
    final d = provider.dashboardData;
    final stats = d?['statsParcours'];
    final eleve = d?['eleveParcours'];
    final seuil = (d?['seuilParcours'] as num?)?.toDouble() ?? 10;
    final theme = Theme.of(context);

    Widget corps;
    if (provider.isLoading && parcours.isEmpty) {
      corps = const Center(child: CircularProgressIndicator());
    } else {
      corps = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          if (eleve != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${eleve['nom_complet'] ?? ''}', style: theme.textTheme.headlineMedium),
                Text('Toute la scolarité, année par année', style: theme.textTheme.bodyMedium),
              ]),
            ),
          if (stats != null)
            Grille(colonnes: 3, [
              CarteChiffre(accent: true, libelle: 'Années', valeur: '${stats['nombre_annees'] ?? 0}'),
              CarteChiffre(libelle: 'Moyenne', valeur: stats['moyenne_globale'] == null ? '—' : note(stats['moyenne_globale'])),
              CarteChiffre(libelle: 'Bulletins', valeur: '${stats['total_bulletins'] ?? 0}'),
            ]),
          if (parcours.any((a) => a['interne'] != false)) _evolution(context, parcours, seuil),
          const Titre('Année par année'),
          if (parcours.isEmpty)
            const Carte(child: Vide(Icons.timeline_rounded, 'Aucun parcours enregistré', detail: 'Les années apparaissent ici dès la première inscription.'))
          else
            for (final item in parcours) _annee(context, item, seuil),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.childId != null ? 'Parcours' : 'Mon parcours'),
        actions: [
          IconButton(
            tooltip: 'Livret de parcours (PDF)',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => ouvrirPdf(context, '$_cheminParcours/livret', 'livret-parcours'),
          ),
        ],
      ),
      body: RefreshIndicator(onRefresh: _charger, child: corps),
    );
  }

  /// Moyenne de chaque période, année par année, avec la moyenne de passage en pointillés.
  Widget _evolution(BuildContext context, List parcours, double seuil) {
    final theme = Theme.of(context);
    // Années de l'école qui ont au moins une moyenne, les six dernières au plus.
    final avecMoyennes = parcours.reversed
        .where((a) => a['interne'] != false && a['trimestres'] is Map && (a['trimestres'] as Map).values.any((p) => p is Map && p['moyenne'] != null))
        .toList();
    final annees = avecMoyennes.length > 6 ? avecMoyennes.sublist(avecMoyennes.length - 6) : avecMoyennes;
    if (annees.isEmpty) return const SizedBox.shrink();
    final periodes = <String>[
      for (final a in annees)
        if (a['trimestres'] is Map) ...(a['trimestres'] as Map).keys.cast<String>(),
    ].toSet().toList();
    // Nuances de la couleur de l'école, de la plus claire (1re période) à la plus foncée.
    final teintes = [for (var i = 0; i < periodes.length; i++) theme.colorScheme.primary.withValues(alpha: periodes.length == 1 ? 1 : 0.35 + 0.65 * i / (periodes.length - 1))];
    const hauteur = 120.0;

    return Carte(
      marge: const EdgeInsets.only(top: 2, bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Évolution des moyennes', style: theme.textTheme.titleSmall),
        const SizedBox(height: 14),
        SizedBox(
          height: hauteur + 22,
          child: Stack(children: [
            Positioned(
              left: 0,
              right: 0,
              top: hauteur * (1 - seuil / 20),
              child: Row(children: [for (var i = 0; i < 40; i++) Expanded(child: Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 2), color: theme.colorScheme.error.withValues(alpha: 0.5)))]),
            ),
            LayoutBuilder(builder: (context, place) {
              final barre = ((place.maxWidth / annees.length - 12) / periodes.length - 3).clamp(4.0, 14.0);
              return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final a in annees)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    SizedBox(
                      height: hauteur,
                      child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var i = 0; i < periodes.length; i++)
                          Builder(builder: (_) {
                            final v = nombre((a['trimestres'] as Map?)?[periodes[i]]?['moyenne']);
                            return Container(
                              width: barre,
                              height: v <= 0 ? 0 : (hauteur * v / 20).clamp(3, hauteur),
                              margin: const EdgeInsets.symmetric(horizontal: 1.5),
                              decoration: BoxDecoration(color: teintes[i], borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
                            );
                          }),
                      ]),
                    ),
                    const SizedBox(height: 6),
                    Text('${a['annee_scolaire']?['nom'] ?? ''}', maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: theme.textTheme.labelSmall?.copyWith(fontSize: annees.length > 3 ? 10 : 11)),
                  ]),
                ),
              ]);
            }),
          ]),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 14, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (var i = 0; i < periodes.length; i++)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: teintes[i], borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 5),
              Text(periodes[i], style: theme.textTheme.labelSmall),
            ]),
          Text('Moyenne de passage : ${_vingt(seuil)}', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.error)),
        ]),
      ]),
    );
  }

  Widget _annee(BuildContext context, dynamic item, double seuil) {
    final theme = Theme.of(context);
    final annee = item['annee_scolaire'];
    final anneeId = annee?['id'];
    final trimestres = (item['trimestres'] as Map?)?.cast<String, dynamic>() ?? {};
    final moyenne = (item['moyenne_annuelle'] as num?)?.toDouble();
    final interne = item['interne'] != false;
    final decision = item['decision'] as String?;
    final motif = '${item['decision_motif'] ?? ''}'.trim();
    final certificat = item['certificat_disponible'] ?? (moyenne != null && moyenne >= seuil);

    // Décision validée par l'école ; sinon, pour un ancien serveur, l'indication de la moyenne.
    String? libelle = item['decision_libelle'] as String?;
    final couleur = switch (decision) {
      'admis' => vert,
      'redouble' || 'abandon' => orange,
      'exclu' => rouge,
      'oriente' || 'transfere' => null,
      _ => item['en_cours'] == true ? null : gris,
    };
    if (libelle == null && decision == null) {
      if (item['en_cours'] == true) {
        libelle = 'Année en cours';
      } else if (moyenne != null) {
        libelle = moyenne >= seuil ? 'Moyenne suffisante' : 'Moyenne insuffisante';
      }
    }

    return Carte(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${annee?['nom'] ?? 'Année'}', style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'Manrope', fontWeight: FontWeight.w700)),
              Text(
                [item['classe']?['nom'] ?? 'Classe', if (item['cycle'] != null) item['cycle'], if (item['est_redoublant'] == true) 'redoublant(e)'].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
              if (!interne)
                Text('Autre établissement : ${item['ecole'] ?? ''}${item['ville'] != null ? ', ${item['ville']}' : ''}', style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
            ]),
          ),
          if (moyenne != null)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(note(moyenne), style: theme.textTheme.titleLarge?.copyWith(color: moyenne < seuil ? rouge : null)),
              Text('moyenne / 20', style: theme.textTheme.labelSmall),
            ]),
        ]),
        if (libelle != null) ...[
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerLeft, child: Etiquette(libelle, couleur)),
        ],
        if (motif.isNotEmpty && motif != 'null') Padding(padding: const EdgeInsets.only(top: 6), child: Text(motif, style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic))),
        if (trimestres.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(children: [
            for (final (i, p) in trimestres.keys.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _periode(theme, p, trimestres[p])),
            ],
          ]),
        ],
        if (interne && anneeId != null) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _lien('Notes', Icons.assignment_outlined, () => context.push('$_base/notes?annee_scolaire_id=$anneeId')),
            _lien('Absences', Icons.event_busy_outlined, () => context.push('$_base/absences?annee_scolaire_id=$anneeId')),
            _lien('Bulletins', Icons.description_outlined, () => context.push('$_base/bulletins?annee_scolaire_id=$anneeId')),
          ]),
          if (certificat == true)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
                onPressed: () => ouvrirPdf(context, '$_cheminParcours/$anneeId/certificat', 'certificat-reussite-${annee?['nom'] ?? anneeId}'),
                icon: const Icon(Icons.workspace_premium_outlined, size: 20),
                label: const Text('Certificat de réussite'),
              ),
            ),
        ],
      ]),
    );
  }

  Widget _periode(ThemeData theme, String nom, dynamic p) {
    final moyenne = p?['moyenne'];
    final rang = p?['rang'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(border: Border.all(color: theme.colorScheme.outlineVariant), borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(moyenne == null ? '—' : note(moyenne), style: theme.textTheme.titleSmall),
        if (rang != null) Text('${rang == 1 ? '1er' : '${rang}e'}${p?['effectif'] != null ? '/${p['effectif']}' : ''}', style: theme.textTheme.labelSmall),
      ]),
    );
  }

  Widget _lien(String texte, IconData icone, VoidCallback aller) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 14), textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        onPressed: aller,
        icon: Icon(icone, size: 18),
        label: Text(texte),
      );
}
