import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/core/utils/ouvrir_pdf.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class CoursEnseignantScreen extends StatelessWidget {
  const CoursEnseignantScreen({super.key});

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Mes cours',
        charger: () => context.read<Api>().get('enseignant/cours'),
        bouton: (context, d, recharger) => (d['affectations'] as List).isEmpty
            ? null
            : FloatingActionButton.extended(
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Déposer un cours'),
                onPressed: () async {
                  await context.push('/enseignant/cours/nouveau');
                  if (context.mounted) await recharger();
                },
              ),
        contenu: (context, d, _) {
          final cours = d['cours'] as List;
          final style = Theme.of(context).textTheme;
          if (cours.isEmpty) return const [Vide(Icons.menu_book_rounded, "Vous n'avez pas encore déposé de cours cette année.")];

          return [
            for (final c in cours)
              Carte(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text('${c['titre']}', style: style.bodyLarge?.copyWith(fontWeight: FontWeight.w600))),
                    const SizedBox(width: 8),
                    ConstrainedBox(constraints: const BoxConstraints(maxWidth: 140), child: Etiquette('${c['etat_libelle']}', switch (c['etat']) { 'publie' => vert, 'masque' => rouge, 'programme' => null, _ => orange })),
                  ]),
                  Text([c['matiere'], (c['classes'] as List).join(', '), if (c['chapitre'] != null) c['chapitre']].join(' · '), style: style.bodyMedium),
                  if (c['etat'] == 'programme') Text('Publication le ${dateCourte(c['publie_le'])}', style: style.bodyMedium),
                  Row(children: [
                    Expanded(child: Text(c['lecteurs'] > 1 ? '${c['lecteurs']} lecteurs' : '${c['lecteurs']} lecteur', style: style.bodyMedium)),
                    BoutonAction(discret: true, texte: 'Ouvrir (${taille(c['taille'])})', icone: Icons.picture_as_pdf_rounded, action: () => ouvrirPdf(context, 'cours/${c['id']}/fichier', '${c['titre']}')),
                  ]),
                ]),
              ),
            Text('Pour modifier, programmer ou supprimer un cours, utilisez le site.', textAlign: TextAlign.center, style: style.bodyMedium),
          ];
        },
      );
}

/// Dépôt d'un PDF pour une ou plusieurs classes.
class CoursDepotScreen extends StatefulWidget {
  const CoursDepotScreen({super.key});

  @override
  State<CoursDepotScreen> createState() => _CoursDepotScreenState();
}

class _CoursDepotScreenState extends State<CoursDepotScreen> {
  final _formulaire = GlobalKey<FormState>();
  final _titre = TextEditingController(), _chapitre = TextEditingController(), _description = TextEditingController();
  final Set<int> _classes = {};
  int? _matiere;
  PlatformFile? _fichier;
  double? _envoi;

  @override
  void dispose() {
    for (final c in [_titre, _chapitre, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _choisir(int max) async {
    final messages = ScaffoldMessenger.of(context);
    try {
      final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
      if (f == null || !mounted) return;
      if (f.extension?.toLowerCase() != 'pdf') return annoncer(messages, 'Seuls les fichiers PDF sont acceptés.', erreur: true);
      if ((await f.length() ?? 0) > max) return annoncer(messages, 'Le fichier ne doit pas dépasser ${taille(max)}.', erreur: true);
      if (!mounted) return;
      setState(() {
        _fichier = f;
        if (_titre.text.trim().isEmpty) _titre.text = f.name.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '').replaceAll('_', ' ');
      });
    } catch (_) {
      annoncer(messages, "Ce fichier n'a pas pu être lu.", erreur: true);
    }
  }

  Future<void> _envoyer(String action) async {
    final messages = ScaffoldMessenger.of(context);
    if (!_formulaire.currentState!.validate()) return;
    if (_classes.isEmpty) return annoncer(messages, 'Choisissez au moins une classe.', erreur: true);
    if (_fichier == null) return annoncer(messages, 'Joignez le fichier PDF du cours.', erreur: true);

    final api = context.read<Api>();
    try {
      final contenu = FormData.fromMap({
        'matiere_id': _matiere,
        'classes': _classes.toList(),
        'titre': _titre.text.trim(),
        if (_chapitre.text.trim().isNotEmpty) 'chapitre': _chapitre.text.trim(),
        if (_description.text.trim().isNotEmpty) 'description': _description.text.trim(),
        'action': action,
        'fichier': MultipartFile.fromBytes(await _fichier!.readAsBytes(), filename: _fichier!.name, contentType: DioMediaType('application', 'pdf')),
      }, ListFormat.multiCompatible);
      final r = await api.post('enseignant/cours', contenu, progression: (fait, total) {
        if (mounted && total > 0) setState(() => _envoi = fait / total);
      });
      annoncer(messages, '${r['message']}');
      if (mounted) context.pop();
    } on ApiException catch (e) {
      annoncer(messages, e.message, erreur: true);
    } catch (_) {
      annoncer(messages, "Ce fichier n'a pas pu être lu. Choisissez-le de nouveau.", erreur: true);
    } finally {
      if (mounted) setState(() => _envoi = null);
    }
  }

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: 'Déposer un cours',
        charger: () => context.read<Api>().get('enseignant/cours'),
        contenu: (context, d, _) {
          final affectations = d['affectations'] as List;
          final max = d['taille_max'] as int;
          final classes = affectations.where((a) => a['matiere']['id'] == _matiere).expand((a) => a['classes'] as List).toList();
          const bord = OutlineInputBorder();
          const espace = SizedBox(height: 14);

          return [
            Form(
              key: _formulaire,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                  icon: Icon(_fichier == null ? Icons.attach_file_rounded : Icons.picture_as_pdf_rounded),
                  label: Text(_fichier?.name ?? 'Choisir le PDF (${taille(max)} maximum)', overflow: TextOverflow.ellipsis, maxLines: 2),
                  onPressed: () => _choisir(max),
                ),
                espace,
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _matiere,
                  decoration: const InputDecoration(labelText: 'Matière', border: bord),
                  items: [for (final a in affectations) DropdownMenuItem(value: a['matiere']['id'] as int, child: Text('${a['matiere']['nom']}', overflow: TextOverflow.ellipsis))],
                  validator: (v) => v == null ? 'Choisissez la matière' : null,
                  onChanged: (v) => setState(() {
                    _matiere = v;
                    final siennes = affectations.where((a) => a['matiere']['id'] == v).expand((a) => a['classes'] as List).toList();
                    _classes
                      ..clear()
                      ..addAll(siennes.length == 1 ? [siennes.first['id'] as int] : const <int>[]);
                  }),
                ),
                if (classes.isNotEmpty) ...[
                  espace,
                  Text('Pour quelles classes ?', style: Theme.of(context).textTheme.bodyMedium),
                  Wrap(spacing: 8, children: [
                    for (final c in classes)
                      FilterChip(label: Text('${c['nom']}'), selected: _classes.contains(c['id']), onSelected: (v) => setState(() => v ? _classes.add(c['id']) : _classes.remove(c['id']))),
                  ]),
                ],
                espace,
                TextFormField(
                    controller: _titre,
                    maxLength: 150,
                    decoration: const InputDecoration(labelText: 'Titre', border: bord, counterText: ''),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Donnez un titre au cours' : null),
                espace,
                TextFormField(controller: _chapitre, maxLength: 150, decoration: const InputDecoration(labelText: 'Chapitre (facultatif)', border: bord, counterText: '')),
                espace,
                TextFormField(controller: _description, maxLines: 3, maxLength: 2000, decoration: const InputDecoration(labelText: 'Consignes (facultatif)', border: bord, counterText: '')),
                const SizedBox(height: 20),
                if (_envoi != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: LinearProgressIndicator(value: _envoi)),
                BoutonAction(texte: 'Publier maintenant', icone: Icons.send_rounded, action: _envoi != null ? null : () => _envoyer('publier')),
                BoutonAction(discret: true, texte: 'Garder en brouillon', icone: Icons.save_outlined, action: _envoi != null ? null : () => _envoyer('brouillon')),
              ]),
            ),
          ];
        },
      );
}
