import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/app_drawer.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class EleveDashboardScreen extends StatefulWidget {
  const EleveDashboardScreen({super.key});

  @override
  State<EleveDashboardScreen> createState() => _EleveDashboardScreenState();
}

class _EleveDashboardScreenState extends State<EleveDashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshData);
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    await Future.wait([
      context.read<EleveProvider>().loadDashboard(),
      context.read<NotificationProvider>().loadNotifications(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final eleveProvider = context.watch<EleveProvider>();
    final theme = Theme.of(context);
    final d = eleveProvider.dashboardData;

    final eleve = d?['eleve'] ?? user?['profile'];
    final classe = d?['classe'] ?? eleve?['classe_actuelle'] ?? eleve?['inscription_active']?['classe'];
    final stats = (d?['stats'] as Map?) ?? const {};
    // Moyenne de l'année en cours, comme sur l'écran des notes.
    final moyenne = stats['moyenne_generale'];
    final notes = ((d?['recent'] as Map?)?['notes'] as List?) ?? const [];
    final prenom = '${eleve?['prenom'] ?? '${user?['name'] ?? ''}'.split(' ').first}';
    final chargement = eleveProvider.isLoading && d == null;

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Accueil'), actions: const [BoutonNotifications(), BoutonProfil()]),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Salutation(prenom: prenom, texte: d?['annee']?['nom'] != null ? 'Votre scolarité en ${d!['annee']['nom']}.' : 'Le résumé de votre scolarité.'),
            Grille([
              CarteChiffre(
                  accent: true,
                  libelle: 'Classe',
                  valeur: '${classe?['nom_complet'] ?? classe?['nom'] ?? (chargement ? '…' : 'Non inscrit')}',
                  aide: classe != null ? 'Inscrit cette année' : null,
                ),
              CarteChiffre(
                  libelle: "Moyenne de l'année",
                  valeur: nombre(moyenne) > 0 ? '${note(moyenne)} / 20' : '—',
                  aide: nombre(moyenne) > 0 ? null : 'Pas encore de note',
                  onTap: () => context.push('/eleve/notes'),
                ),
              CarteChiffre(
                  libelle: 'Absences',
                  valeur: '${stats['total_absences'] ?? 0}',
                  aide: (stats['absences_non_justifiees'] ?? 0) > 0 ? '${stats['absences_non_justifiees']} à justifier' : 'Toutes justifiées',
                  ton: (stats['absences_non_justifiees'] ?? 0) > 0 ? rouge : vert,
                  onTap: () => context.push('/eleve/absences'),
                ),
              CarteChiffre(
                  libelle: 'Bulletins',
                  valeur: '${stats['nb_bulletins'] ?? 0}',
                  onTap: () => context.push('/eleve/bulletins'),
                ),
            ]),
            const Titre('Mes services'),
            Groupe([
              Raccourci(icone: Icons.assignment_outlined, titre: 'Mes notes', detail: 'Toutes les évaluations, par matière', onTap: () => context.push('/eleve/notes')),
              Raccourci(icone: Icons.event_busy_outlined, titre: 'Mes absences', detail: 'Justifiées ou à justifier', onTap: () => context.push('/eleve/absences')),
              Raccourci(icone: Icons.description_outlined, titre: 'Mes bulletins', detail: 'À consulter ou télécharger en PDF', onTap: () => context.push('/eleve/bulletins')),
              Raccourci(icone: Icons.timeline_rounded, titre: 'Mon parcours', detail: 'Année par année, depuis l’inscription', onTap: () => context.push('/eleve/parcours')),
              Raccourci(icone: Icons.calendar_month_outlined, titre: 'Emploi du temps', detail: 'Les cours de la semaine', onTap: () => context.push('/eleve/emploi')),
              Raccourci(icone: Icons.menu_book_outlined, titre: 'Mes cours', detail: 'Documents déposés par les enseignants', onTap: () => context.push('/eleve/cours')),
              Raccourci(icone: Icons.payments_outlined, titre: 'Frais et paiements', detail: 'Ce qui est payé et ce qui reste', onTap: () => context.push('/eleve/paiements')),
            ]),
            if (notes.isNotEmpty) ...[
              Titre('Dernières notes', action: TextButton(onPressed: () => context.push('/eleve/notes'), child: const Text('Tout voir'))),
              Groupe([
                for (final n in notes.take(4))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${n['evaluation']?['matiere']?['nom'] ?? ''}', style: theme.textTheme.titleSmall),
                          Text('${n['evaluation']?['nom'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Text('${note(n['note'])} / ${note(n['bareme'] ?? 20)}',
                          style: theme.textTheme.titleSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                    ]),
                  ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}
