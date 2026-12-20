import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/core/utils/ouvrir_pdf.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';

/// Frais dus, paiements et reçus, pour l'élève ou l'un des enfants du parent.
class PaiementsScreen extends StatefulWidget {
  final int? childId;
  const PaiementsScreen({super.key, this.childId});

  @override
  State<PaiementsScreen> createState() => _PaiementsScreenState();
}

class _PaiementsScreenState extends State<PaiementsScreen> {
  int? _annee;

  String get _chemin => widget.childId == null ? 'eleve/paiements' : 'parent/eleve/${widget.childId}/paiements';

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Frais et paiements',
        charger: () => context.read<Api>().get(_chemin, {if (_annee != null) 'annee': _annee}),
        contenu: (context, d, recharger) {
          final frais = d['frais'] as List, paiements = d['paiements'] as List, annees = d['annees'] as List;
          final monnaie = '${d['monnaie'] ?? ''}';

          return [
            if (annees.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<int>(
                  key: ValueKey(d['annee']?['id']),
                  initialValue: d['annee']?['id'],
                  decoration: const InputDecoration(labelText: 'Année scolaire', border: OutlineInputBorder()),
                  items: [for (final a in annees) DropdownMenuItem(value: a['id'] as int, child: Text('${a['nom']}'))],
                  onChanged: (id) {
                    _annee = id;
                    recharger();
                  },
                ),
              ),
            if (d['totaux'] != null && frais.isNotEmpty) _resume(context, d['totaux'], monnaie),
            if (d['bulletins_bloques'] == true) const Avis("Des frais sont en retard : les bulletins de cette année seront visibles une fois la situation réglée."),
            if (nombre(d['totaux']?['avance']) > 0) Avis("Avance disponible : ${montant(d['totaux']['avance'], monnaie)}. Elle sera utilisée pour les prochains frais.", couleur: vert),
            if (frais.isEmpty && paiements.isEmpty) const Vide(Icons.receipt_long_rounded, "Aucun frais n'est enregistré pour cette année."),
            if (frais.isNotEmpty) const Titre('Ce qui est à payer'),
            for (final f in frais) _frais(context, f, monnaie),
            if (paiements.isNotEmpty) const Titre('Paiements reçus'),
            for (final p in paiements) _paiement(context, p, monnaie),
          ];
        },
      );

  Widget _resume(BuildContext context, Map totaux, String monnaie) {
    final du = nombre(totaux['du']), paye = nombre(totaux['paye']), retard = nombre(totaux['retard']);
    final style = Theme.of(context).textTheme;

    return Carte(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Reste à payer', style: style.bodyMedium),
        const SizedBox(height: 4),
        FittedBox(fit: BoxFit.scaleDown, child: Text(montant(totaux['reste'], monnaie), style: style.headlineMedium?.copyWith(fontSize: 28))),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: du > 0 ? (paye / du).clamp(0, 1).toDouble() : 1, minHeight: 10, color: vert, backgroundColor: vert.withValues(alpha: 0.15)),
        ),
        const SizedBox(height: 8),
        Text('${montant(paye, monnaie)} payés sur ${montant(du, monnaie)}', style: style.bodyMedium),
        if (nombre(totaux['reduction']) > 0) Text('Réduction accordée : ${montant(totaux['reduction'], monnaie)}', style: style.bodyMedium),
        if (retard > 0) ...[const SizedBox(height: 10), Etiquette('En retard : ${montant(retard, monnaie)}', rouge)],
      ]),
    );
  }

  Widget _frais(BuildContext context, Map f, String monnaie) {
    final style = Theme.of(context).textTheme;
    final couleur = switch (f['statut']) { 'paye' || 'exonere' => vert, 'retard' => rouge, 'partiel' => orange, _ => bleu };
    final reste = nombre(f['reste']), retard = nombre(f['jours_de_retard']).round();

    return Carte(
      bord: retard > 0 ? rouge.withValues(alpha: 0.4) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text('${f['libelle']}', style: style.bodyLarge?.copyWith(fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          Etiquette('${f['statut_libelle']}', couleur),
        ]),
        const SizedBox(height: 8),
        Text(reste > 0 ? 'Reste ${montant(reste, monnaie)} sur ${montant(f['montant'], monnaie)}' : montant(f['montant'], monnaie), style: style.bodyLarge?.copyWith(fontSize: 15)),
        const SizedBox(height: 2),
        Text('À payer avant le ${dateCourte(f['date_limite'])}${retard > 0 ? ' ($retard jour${retard > 1 ? 's' : ''} de retard)' : ''}', style: style.bodyMedium),
      ]),
    );
  }

  Widget _paiement(BuildContext context, Map p, String monnaie) {
    final style = Theme.of(context).textTheme;
    final annule = p['statut'] == 'annule';

    return Carte(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(montant(p['montant'], monnaie),
                style: style.bodyLarge?.copyWith(fontWeight: FontWeight.w700, decoration: annule ? TextDecoration.lineThrough : null)),
          ),
          if (annule) const Etiquette('Annulé', rouge),
        ]),
        const SizedBox(height: 4),
        Text('${dateCourte(p['date'])} · ${p['mode']} · n° ${p['numero']}', style: style.bodyMedium),
        Align(
          alignment: Alignment.centerRight,
          child: BoutonAction(discret: true, texte: 'Voir le reçu', icone: Icons.picture_as_pdf_rounded, action: () => ouvrirPdf(context, '$_chemin/${p['id']}/recu', 'recu-${p['numero']}')),
        ),
      ]),
    );
  }
}
