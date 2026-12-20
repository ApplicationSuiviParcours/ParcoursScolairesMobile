import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Création ou modification d'une évaluation.
class EvaluationFormScreen extends StatefulWidget {
  final int? id;
  const EvaluationFormScreen({super.key, this.id});

  @override
  State<EvaluationFormScreen> createState() => _EvaluationFormScreenState();
}

class _EvaluationFormScreenState extends State<EvaluationFormScreen> {
  final _formulaire = GlobalKey<FormState>();
  final _nom = TextEditingController(), _coefficient = TextEditingController(text: '1'), _bareme = TextEditingController(text: '20'), _description = TextEditingController();
  int? _affectation;
  String? _periode, _type;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    for (final c in [_nom, _coefficient, _bareme, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<Map<String, dynamic>> _charger() async {
    final api = context.read<Api>();
    final bord = await api.get('enseignant/dashboard');
    if (widget.id != null && _type == null) {
      final e = (await api.get('enseignant/evaluations/${widget.id}'))['data'];
      _nom.text = '${e['nom']}';
      _coefficient.text = note(e['coefficient']);
      _bareme.text = note(e['bareme']);
      _description.text = '${e['description'] ?? ''}';
      _type = e['type'];
      _periode = e['periode'];
      _date = lireDate(e['date_evaluation']) ?? _date;
    }
    return bord;
  }

  double? _lire(String texte) => double.tryParse(texte.trim().replaceFirst(',', '.'));

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    final messages = ScaffoldMessenger.of(context);
    final api = context.read<Api>();
    final donnees = {
      if (widget.id == null) 'matiere_classe_id': _affectation,
      'nom': _nom.text.trim(),
      'type': _type,
      'periode': _periode,
      'date_evaluation': dateApi(_date),
      'coefficient': _lire(_coefficient.text),
      'bareme': _lire(_bareme.text),
      'description': _description.text.trim().isEmpty ? null : _description.text.trim(),
    };

    try {
      final r = widget.id == null ? await api.post('enseignant/evaluations', donnees) : await api.put('enseignant/evaluations/${widget.id}', donnees);
      annoncer(messages, '${r['message']}');
      if (!mounted) return;
      // Après une création, on enchaîne sur la saisie des notes.
      widget.id == null ? context.pushReplacement('/enseignant/evaluations/${r['evaluation']['id']}') : context.pop(true);
    } on ApiException catch (e) {
      annoncer(messages, e.message, erreur: true);
    }
  }

  String? Function(String?) _entre(double min, double max) => (v) {
        final n = _lire(v ?? '');
        return n == null || n < min || n > max ? 'De ${note(min)} à ${note(max)}' : null;
      };

  @override
  Widget build(BuildContext context) => PageChargee(
        titre: widget.id == null ? 'Nouvelle évaluation' : "Modifier l'évaluation",
        charger: _charger,
        contenu: (context, d, _) {
          final affectations = d['assignments'] as List, periodes = d['periodes'] as List;
          if (widget.id == null && affectations.isEmpty) return const [Vide(Icons.school_rounded, "Aucune classe ne vous est confiée cette année. Contactez l'administration.")];
          const bord = OutlineInputBorder();
          const espace = SizedBox(height: 14);

          return [
            Form(
              key: _formulaire,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (widget.id == null) ...[
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _affectation,
                    decoration: const InputDecoration(labelText: 'Classe et matière', border: bord),
                    items: [for (final a in affectations) DropdownMenuItem(value: a['matiere_classe_id'] as int, child: Text('${a['classe_nom']}, ${a['matiere_nom']}', overflow: TextOverflow.ellipsis))],
                    validator: (v) => v == null ? 'Choisissez la classe' : null,
                    onChanged: (v) => _affectation = v,
                  ),
                  espace,
                ],
                TextFormField(
                    controller: _nom,
                    maxLength: 255,
                    decoration: const InputDecoration(labelText: "Nom de l'évaluation", border: bord, counterText: ''),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Donnez un nom' : null),
                espace,
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Type', border: bord),
                  items: [for (final t in (d['types'] as Map).entries) DropdownMenuItem(value: '${t.key}', child: Text('${t.value}'))],
                  validator: (v) => v == null ? 'Choisissez le type' : null,
                  onChanged: (v) => _type = v,
                ),
                espace,
                DropdownButtonFormField<String>(
                  initialValue: periodes.contains(_periode) ? _periode : null,
                  decoration: const InputDecoration(labelText: 'Période', border: bord),
                  items: [for (final p in periodes) DropdownMenuItem(value: '$p', child: Text('$p'))],
                  validator: (v) => v == null ? 'Choisissez la période' : null,
                  onChanged: (v) => _periode = v,
                ),
                espace,
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  icon: const Icon(Icons.event_rounded),
                  label: Text('Date : ${dateCourte(_date)}'),
                  onPressed: () async {
                    final choix = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(_date.year - 2), lastDate: DateTime(_date.year + 2));
                    if (choix != null) setState(() => _date = choix);
                  },
                ),
                espace,
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: TextFormField(controller: _bareme, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Noté sur', border: bord), validator: _entre(1, 100))),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: _coefficient, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Coefficient', border: bord), validator: _entre(0.5, 10))),
                ]),
                espace,
                TextFormField(controller: _description, maxLines: 3, maxLength: 2000, decoration: const InputDecoration(labelText: 'Description (facultatif)', border: bord, counterText: '')),
                const SizedBox(height: 20),
                BoutonAction(texte: 'Enregistrer', icone: Icons.check_rounded, action: _enregistrer),
              ]),
            ),
          ];
        },
      );
}
