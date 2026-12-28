import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:gestparc/shared/widgets/tableau_de_bord.dart';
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
    final d = eleveProvider.dashboardData;

    final eleve = d?['eleve'] ?? user?['profile'];
    final classe = d?['classe'] ?? eleve?['classe_actuelle'] ?? eleve?['inscription_active']?['classe'];
    final stats = (d?['stats'] as Map?) ?? const {};
    // Moyenne de l'année en cours, comme sur l'écran des notes.
    final moyenne = stats['moyenne_generale'];
    final prenom = '${eleve?['prenom'] ?? '${user?['name'] ?? ''}'.split(' ').first}';
    final chargement = eleveProvider.isLoading && d == null;

    return Scaffold(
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
            ]),
            const Titre('Tableau de bord'),
            TableauDeBord(base: '/eleve', aJustifier: (stats['absences_non_justifiees'] as num?)?.toInt() ?? 0),
          ],
        ),
      ),
    );
  }
}
