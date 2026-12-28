import 'package:flutter/material.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';

/// Emploi du temps de la semaine, un onglet par jour (celui d'aujourd'hui s'ouvre d'abord).
/// Pour l'enseignant, chaque cours indique la classe au lieu du professeur.
class EmploiScreen extends StatefulWidget {
  final int? childId;
  final bool enseignant;
  const EmploiScreen({super.key, this.childId, this.enseignant = false});

  @override
  State<EmploiScreen> createState() => _EmploiScreenState();
}

class _EmploiScreenState extends State<EmploiScreen> {
  static const _jours = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    if (!mounted) return;
    await context.read<EleveProvider>().loadEmploi(childId: widget.childId, enseignant: widget.enseignant);
  }

  static String _heure(Object? h) {
    final t = '${h ?? ''}';
    return t.length >= 5 ? t.substring(0, 5) : t;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EleveProvider>();
    final cours = [...(provider.dashboardData?['emploi'] as List? ?? const [])]..sort((a, b) => _heure(a['heure_debut']).compareTo(_heure(b['heure_debut'])));
    // Le samedi n'apparaît que si l'école y donne cours.
    final nbJours = cours.any((c) => c['jour'] == 6) ? 6 : 5;
    final aujourdhui = DateTime.now().weekday;
    final ouvert = aujourdhui <= nbJours ? aujourdhui - 1 : 0;

    return DefaultTabController(
      length: nbJours,
      initialIndex: ouvert,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Emploi du temps'),
          bottom: TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [for (var i = 0; i < nbJours; i++) Tab(text: _jours[i])]),
        ),
        body: provider.isLoading && cours.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : provider.error != null && cours.isEmpty
                ? Vide(Icons.cloud_off_rounded, provider.error!)
                : TabBarView(children: [
                    for (var i = 0; i < nbJours; i++) _jour(context, i + 1, cours.where((c) => c['jour'] == i + 1).toList()),
                  ]),
      ),
    );
  }

  Widget _jour(BuildContext context, int jour, List cours) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (cours.isEmpty)
            Carte(child: Vide(Icons.event_available_outlined, 'Pas de cours le ${_jours[jour - 1].toLowerCase()}'))
          else
            Groupe([
              for (final c in cours)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 56,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_heure(c['heure_debut']), style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
                        Text(_heure(c['heure_fin']), style: theme.textTheme.bodySmall),
                      ]),
                    ),
                    Container(width: 3, height: 40, margin: const EdgeInsets.only(right: 14), decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2))),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${c['matiere']?['nom'] ?? 'Matière'}', style: theme.textTheme.titleSmall),
                        if (widget.enseignant && c['classe'] != null)
                          Text('${c['classe']['nom_complet'] ?? c['classe']['nom'] ?? ''}', style: theme.textTheme.bodySmall)
                        else if (c['enseignant'] != null)
                          Text('${c['enseignant']['nom_complet'] ?? '${c['enseignant']['prenom'] ?? ''} ${c['enseignant']['nom'] ?? ''}'.trim()}', style: theme.textTheme.bodySmall),
                      ]),
                    ),
                    if ('${c['salle'] ?? ''}'.isNotEmpty && c['salle'] != null) Etiquette('${c['salle']}', gris),
                  ]),
                ),
            ]),
        ],
      ),
    );
  }
}
