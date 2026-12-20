import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class EvaluationsScreen extends StatefulWidget {
  const EvaluationsScreen({super.key});

  @override
  State<EvaluationsScreen> createState() => _EvaluationsScreenState();
}

class _EvaluationsScreenState extends State<EvaluationsScreen> {
  final List<dynamic> _suite = [];
  int _page = 1;

  Future<Map<String, dynamic>> _charger() async {
    final d = await context.read<Api>().get('enseignant/evaluations');
    _suite.clear();
    _page = 1;
    return d;
  }

  Future<void> _plus() async {
    try {
      final d = await context.read<Api>().get('enseignant/evaluations', {'page': _page + 1});
      if (mounted) {
        setState(() {
          _page++;
          _suite.addAll(d['data'] as List);
        });
      }
    } on ApiException catch (e) {
      if (mounted) annoncer(ScaffoldMessenger.of(context), e.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Évaluations',
        charger: _charger,
        bouton: (context, d, recharger) => FloatingActionButton.extended(
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nouvelle'),
          onPressed: () async {
            await context.push('/enseignant/evaluations/nouvelle');
            if (context.mounted) await recharger();
          },
        ),
        contenu: (context, d, recharger) {
          final toutes = [...d['data'] as List, ..._suite];
          if (toutes.isEmpty) return const [Vide(Icons.assignment_rounded, 'Aucune évaluation cette année. Créez la première avec le bouton « Nouvelle ».')];

          return [
            for (final e in toutes) _carte(context, e, recharger),
            if (_page < (d['meta']?['last_page'] ?? 1)) BoutonAction(discret: true, texte: 'Voir les précédentes', icone: Icons.expand_more_rounded, action: _plus),
          ];
        },
      );

  Widget _carte(BuildContext context, Map e, Future<void> Function() recharger) {
    final style = Theme.of(context).textTheme;
    final notes = e['notes_count'] as int;
    final passee = !(lireDate(e['date_evaluation'])?.isAfter(DateTime.now()) ?? false);

    return Carte(
      onTap: () async {
        await context.push('/enseignant/evaluations/${e['id']}');
        if (context.mounted) await recharger();
      },
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${e['nom']}', style: style.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text('${e['classe']?['nom'] ?? ''}, ${e['matiere']?['nom'] ?? ''}', style: style.bodyMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Etiquette(notes > 0 ? '$notes note${notes > 1 ? 's' : ''}' : (passee ? 'Notes à saisir' : 'À venir'), notes > 0 ? vert : (passee ? orange : bleu)),
          Text('${dateCourte(e['date_evaluation'])} · sur ${note(e['bareme'])} · coef. ${note(e['coefficient'])}', style: style.bodyMedium),
        ]),
      ]),
    );
  }
}
