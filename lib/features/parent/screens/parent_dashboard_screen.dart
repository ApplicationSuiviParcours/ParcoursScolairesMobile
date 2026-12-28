import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';
import 'package:gestparc/features/parent/providers/parent_provider.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/app_drawer.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Accueil du parent : ses enfants, avec leurs chiffres clés.
class ParentDashboardScreen extends StatefulWidget {
  const ParentDashboardScreen({super.key});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshData);
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    await Future.wait([
      context.read<ParentProvider>().loadDashboard(),
      context.read<NotificationProvider>().loadNotifications(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<ParentProvider>();
    final stats = provider.statsGlobal ?? const {};
    final enfants = provider.enfants;
    final prenom = '${user?['profile']?['prenom'] ?? '${user?['name'] ?? ''}'.split(' ').first}';

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Accueil'), actions: const [BoutonNotifications(), BoutonProfil()]),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Salutation(prenom: prenom, texte: 'Suivez la scolarité de vos enfants.'),
            Grille([
              CarteChiffre(accent: true, libelle: enfants.length > 1 ? 'Enfants suivis' : 'Enfant suivi', valeur: '${stats['total_enfants'] ?? enfants.length}'),
              CarteChiffre(libelle: 'Absences', valeur: '${stats['total_absences'] ?? 0}', aide: 'Tous enfants confondus'),
            ]),
            Titre(enfants.length > 1 ? 'Mes enfants' : 'Mon enfant'),
            if (provider.isLoading && enfants.isEmpty)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else if (provider.error != null && enfants.isEmpty)
              Carte(child: Vide(Icons.cloud_off_rounded, provider.error!))
            else if (enfants.isEmpty)
              const Carte(child: Vide(Icons.family_restroom_rounded, 'Aucun enfant relié à votre compte', detail: "Demandez à l'école de vous relier à la fiche de votre enfant."))
            else
              for (final e in enfants) _enfant(context, e),
          ],
        ),
      ),
    );
  }

  Widget _enfant(BuildContext context, dynamic e) {
    final theme = Theme.of(context);
    final s = e['stats'] ?? const {};
    final classe = e['classe_actuelle']?['nom_complet'] ?? e['inscription_active']?['classe']?['nom_complet'];
    final moyenne = nombre(s['moyenne_generale'] ?? s['moyenne']);
    final aJustifier = (s['absences_non_justifiees'] as num?)?.toInt() ?? 0;

    Widget chiffre(String valeur, String libelle, {Color? couleur}) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(valeur, style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'Manrope', fontWeight: FontWeight.w700, color: couleur)),
            Text(libelle, style: theme.textTheme.bodySmall),
          ]),
        );

    return Carte(
      onTap: () {
        context.read<ParentProvider>().selectEnfant(e);
        context.push('/parent/enfant/${e['id']}');
      },
      child: Column(children: [
        Row(children: [
          Avatar(photo: '${e['photo'] ?? ''}', nom: '${e['nom_complet'] ?? '${e['prenom']} ${e['nom']}'}', rayon: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${e['nom_complet'] ?? '${e['prenom']} ${e['nom']}'}', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, children: [
                Etiquette(classe != null ? '$classe' : 'Non inscrit', classe != null ? null : gris),
                if (e['matricule'] != null) Etiquette('${e['matricule']}', gris),
              ]),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
        ]),
        const SizedBox(height: 14),
        Divider(color: theme.colorScheme.outlineVariant),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          chiffre(moyenne > 0 ? '${note(moyenne)}/20' : '—', 'Moyenne'),
          chiffre('${s['total_absences'] ?? 0}', aJustifier > 0 ? '$aJustifier à justifier' : 'Absences', couleur: aJustifier > 0 ? orange : null),
          chiffre('${s['total_bulletins'] ?? 0}', 'Bulletins'),
        ]),
      ]),
    );
  }
}
