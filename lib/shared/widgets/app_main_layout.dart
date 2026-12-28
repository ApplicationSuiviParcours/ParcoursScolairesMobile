import 'package:flutter/material.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String route;

  const NavItem({required this.icon, required this.activeIcon, required this.label, required this.route});
}

/// Cadre commun : l'écran et la barre de navigation du bas.
class AppMainLayout extends StatelessWidget {
  final Widget child;

  const AppMainLayout({super.key, required this.child});

  static List<NavItem> elements(String role) {
    final base = '/$role';
    const notifications = NavItem(icon: Icons.notifications_none_rounded, activeIcon: Icons.notifications_rounded, label: 'Notifications', route: '/notifications');
    const compte = NavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Compte', route: '/profile');
    final accueil = NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Accueil', route: base);

    return switch (role) {
      'eleve' => [
          accueil,
          NavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: 'Notes', route: '$base/notes'),
          NavItem(icon: Icons.calendar_today_outlined, activeIcon: Icons.calendar_today_rounded, label: 'Horaires', route: '$base/emploi'),
          notifications,
          compte,
        ],
      'enseignant' => [
          accueil,
          NavItem(icon: Icons.how_to_reg_outlined, activeIcon: Icons.how_to_reg_rounded, label: 'Appel', route: '$base/appel'),
          NavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: 'Notes', route: '$base/evaluations'),
          notifications,
          compte,
        ],
      _ => [accueil, notifications, compte],
    };
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final role = context.watch<AuthProvider>().role ?? 'eleve';
    final nonLues = context.watch<NotificationProvider>().unreadCount;
    final items = elements(role);

    var actif = items.indexWhere((item) => location == item.route);
    if (actif == -1 && location.startsWith('/$role')) actif = 0;
    final theme = Theme.of(context);

    return Scaffold(
      body: child,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant))),
        child: NavigationBar(
          selectedIndex: actif < 0 ? 0 : actif,
          indicatorColor: actif < 0 ? Colors.transparent : null,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) {
            final route = items[i].route;
            if (route == location) return;
            route == '/notifications' || route == '/profile' ? context.push(route) : context.go(route);
          },
          destinations: [
            for (final item in items)
              NavigationDestination(
                icon: item.route == '/notifications' && nonLues > 0
                    ? Badge(label: Text(nonLues > 9 ? '9+' : '$nonLues'), backgroundColor: const Color(0xFFDC2626), child: Icon(item.icon))
                    : Icon(item.icon),
                selectedIcon: Icon(item.activeIcon),
                label: item.label,
              ),
          ],
        ),
      ),
    );
  }
}
