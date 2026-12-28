import 'package:flutter/material.dart';
import 'package:gestparc/core/theme/app_theme.dart';
import 'package:gestparc/core/theme/theme_provider.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/etablissement/etablissement_provider.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Menu latéral, sobre comme celui du site : école, utilisateur, liens, mode sombre, déconnexion.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static const _roles = {'eleve': 'Élève', 'parent': 'Parent', 'enseignant': 'Enseignant'};

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final ecole = context.watch<EtablissementProvider>();
    final theme = Theme.of(context);
    final user = auth.user;
    final role = auth.role ?? '';

    void aller(String route, {bool remplacer = false}) {
      Navigator.pop(context);
      remplacer ? context.go(route) : context.push(route);
    }

    Widget lien(IconData icone, String texte, String route, {bool remplacer = false}) => ListTile(
          dense: true,
          visualDensity: const VisualDensity(vertical: -1),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: Icon(icone, size: 22),
          title: Text(texte, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
          onTap: () => aller(route, remplacer: remplacer),
        );

    Widget rubrique(String texte) => Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
          child: Text(texte.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 0.8, fontWeight: FontWeight.w600)),
        );

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.82,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(20))),
      child: SafeArea(
        child: Column(children: [
          // École
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: ecole.logo == null ? ecole.couleurClaire : Colors.white, borderRadius: BorderRadius.circular(12), border: ecole.logo == null ? null : Border.all(color: theme.colorScheme.outlineVariant)),
                clipBehavior: Clip.antiAlias,
                child: ecole.logo != null
                    ? Image.memory(ecole.logo!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded))
                    : Text(Avatar.initiales(ecole.nom ?? "GEST'PARC"), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(ecole.nom ?? "GEST'PARC", maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall)),
              IconButton(tooltip: 'Fermer', icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
            ]),
          ),
          Divider(color: theme.colorScheme.outlineVariant),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8), children: [
              // Utilisateur
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Row(children: [
                  Avatar.utilisateur(user, rayon: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${user?['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                      Text(_roles[role] ?? role, style: theme.textTheme.bodySmall),
                    ]),
                  ),
                ]),
              ),
              rubrique('Menu'),
              lien(Icons.home_outlined, 'Accueil', '/$role', remplacer: true),
              if (role == 'eleve') ...[
                lien(Icons.assignment_outlined, 'Mes notes', '/eleve/notes'),
                lien(Icons.event_busy_outlined, 'Mes absences', '/eleve/absences'),
                lien(Icons.description_outlined, 'Mes bulletins', '/eleve/bulletins'),
                lien(Icons.timeline_rounded, 'Mon parcours', '/eleve/parcours'),
                lien(Icons.calendar_month_outlined, 'Emploi du temps', '/eleve/emploi'),
                lien(Icons.menu_book_outlined, 'Mes cours', '/eleve/cours'),
                lien(Icons.payments_outlined, 'Frais et paiements', '/eleve/paiements'),
              ],
              if (role == 'enseignant') ...[
                lien(Icons.how_to_reg_outlined, "Faire l'appel", '/enseignant/appel'),
                lien(Icons.assignment_outlined, 'Évaluations et notes', '/enseignant/evaluations'),
                lien(Icons.menu_book_outlined, 'Mes cours', '/enseignant/cours'),
              ],
              rubrique('Général'),
              lien(Icons.notifications_none_rounded, 'Notifications', '/notifications'),
              lien(Icons.person_outline_rounded, 'Mon compte', '/profile'),
              SwitchListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                secondary: Icon(themeProvider.isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined, size: 22),
                title: Text('Mode sombre', style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
                value: themeProvider.isDarkMode,
                onChanged: (_) => themeProvider.toggleTheme(),
              ),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                leading: Icon(Icons.logout_rounded, size: 22, color: theme.colorScheme.error),
                title: Text('Se déconnecter', style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w500, color: theme.colorScheme.error)),
                onTap: () => _deconnexion(context, auth),
              ),
            ]),
          ),
          // Signature
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Image.asset('assets/images/logo_embleme.png', width: 22, height: 22),
              const SizedBox(width: 8),
              Text('GEST’PARC', style: theme.textTheme.labelMedium?.copyWith(fontFamily: AppTheme.titres, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            ]),
          ),
        ]),
      ),
    );
  }

  void _deconnexion(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Vous devrez saisir à nouveau votre identifiant et votre mot de passe.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626), minimumSize: const Size(64, 40)),
            onPressed: () {
              Navigator.pop(ctx);
              auth.logout();
            },
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}
