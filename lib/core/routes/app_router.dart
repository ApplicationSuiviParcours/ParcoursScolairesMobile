import 'package:go_router/go_router.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/auth/screens/change_password_screen.dart';
import 'package:gestparc/features/auth/screens/login_screen.dart';
import 'package:gestparc/features/eleve/screens/eleve_dashboard_screen.dart';
import 'package:gestparc/features/eleve/screens/notes_screen.dart';
import 'package:gestparc/features/eleve/screens/absences_screen.dart';
import 'package:gestparc/features/eleve/screens/bulletins_screen.dart';
import 'package:gestparc/features/eleve/screens/bulletin_detail_screen.dart';
import 'package:gestparc/features/eleve/screens/emploi_screen.dart';
import 'package:gestparc/features/eleve/screens/parcours_screen.dart';
import 'package:gestparc/features/parent/screens/parent_dashboard_screen.dart';
import 'package:gestparc/features/parent/screens/enfant_detail_screen.dart';

import 'package:gestparc/features/notifications/screens/notification_screen.dart';
import 'package:gestparc/shared/screens/profile_screen.dart';
import 'package:gestparc/shared/screens/settings_screen.dart';
import 'package:gestparc/shared/widgets/app_main_layout.dart';
import 'package:flutter/material.dart';

class AppRouter {
  final AuthProvider authProvider;

  AppRouter(this.authProvider);

  late final GoRouter router = GoRouter(
    initialLocation: '/login',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final authStatus = authProvider.status;
      final isGoingToLogin = state.matchedLocation == '/login';

      if (authStatus == AuthState.unauthenticated && !isGoingToLogin) {
        return '/login';
      }

      final isChangingPassword = state.matchedLocation == '/change-password';

      if (authStatus == AuthState.authenticated && authProvider.mustChangePassword) {
        return isChangingPassword ? null : '/change-password';
      }

      if (authStatus == AuthState.authenticated && (isGoingToLogin || isChangingPassword)) {
        if (authProvider.role == 'eleve') {
          return '/eleve';
        } else if (authProvider.role == 'parent') {
          return '/parent';
        }
        return '/eleve';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/change-password',
        name: 'change_password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      
      // Main App Shell Route
      ShellRoute(
        builder: (context, state, child) => AppMainLayout(child: child),
        routes: [
          // Eleve Routes
          GoRoute(
            path: '/eleve',
            name: 'eleve_dashboard',
            builder: (context, state) => const EleveDashboardScreen(),
            routes: [
              GoRoute(
                path: 'parcours',
                name: 'eleve_parcours',
                builder: (context, state) => const ParcoursScreen(),
              ),
              GoRoute(
                path: 'notes',
                name: 'eleve_notes',
                builder: (context, state) {
                  final queryParam = state.uri.queryParameters['annee_scolaire_id'];
                  final anneeId = queryParam != null ? int.tryParse(queryParam) : null;
                  return NotesScreen(anneeScolaireId: anneeId);
                },
              ),
              GoRoute(
                path: 'absences',
                name: 'eleve_absences',
                builder: (context, state) {
                  final queryParam = state.uri.queryParameters['annee_scolaire_id'];
                  final anneeId = queryParam != null ? int.tryParse(queryParam) : null;
                  return AbsencesScreen(anneeScolaireId: anneeId);
                },
              ),
              GoRoute(
                path: 'bulletins',
                name: 'eleve_bulletins',
                builder: (context, state) {
                  final queryParam = state.uri.queryParameters['annee_scolaire_id'];
                  final anneeId = queryParam != null ? int.tryParse(queryParam) : null;
                  return BulletinsScreen(anneeScolaireId: anneeId);
                },
                routes: [
                  GoRoute(
                    path: ':id',
                    name: 'eleve_bulletin_detail',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return BulletinDetailScreen(bulletinId: id);
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'emploi',
                name: 'eleve_emploi',
                builder: (context, state) => const EmploiScreen(),
              ),
            ],
          ),
          
          // Parent Routes
          GoRoute(
            path: '/parent',
            name: 'parent_dashboard',
            builder: (context, state) => const ParentDashboardScreen(),
            routes: [
              GoRoute(
                path: 'enfant/:id',
                name: 'enfant_detail',
                builder: (context, state) => const EnfantDetailScreen(),
                routes: [
                  GoRoute(
                    path: 'parcours',
                    name: 'parent_enfant_parcours',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return ParcoursScreen(childId: id);
                    },
                  ),
                  GoRoute(
                    path: 'notes',
                    name: 'parent_enfant_notes',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      final queryParam = state.uri.queryParameters['annee_scolaire_id'];
                      final anneeId = queryParam != null ? int.tryParse(queryParam) : null;
                      return NotesScreen(childId: id, anneeScolaireId: anneeId);
                    },
                  ),
                  GoRoute(
                    path: 'absences',
                    name: 'parent_enfant_absences',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      final queryParam = state.uri.queryParameters['annee_scolaire_id'];
                      final anneeId = queryParam != null ? int.tryParse(queryParam) : null;
                      return AbsencesScreen(childId: id, anneeScolaireId: anneeId);
                    },
                  ),
                  GoRoute(
                    path: 'bulletins',
                    name: 'parent_enfant_bulletins',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      final queryParam = state.uri.queryParameters['annee_scolaire_id'];
                      final anneeId = queryParam != null ? int.tryParse(queryParam) : null;
                      return BulletinsScreen(childId: id, anneeScolaireId: anneeId);
                    },
                    routes: [
                      GoRoute(
                        path: ':bulletinId',
                        name: 'parent_enfant_bulletin_detail',
                        builder: (context, state) {
                          final id = int.parse(state.pathParameters['id']!);
                          final bulletinId = int.parse(state.pathParameters['bulletinId']!);
                          return BulletinDetailScreen(bulletinId: bulletinId, childId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'emploi',
                    name: 'parent_enfant_emploi',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return EmploiScreen(childId: id);
                    },
                  ),
                ],
              ),
            ],
          ),



          // Shared Shell Routes
          GoRoute(
            path: '/notifications',
            name: 'notifications',
            builder: (context, state) => const NotificationScreen(),
          ),
          GoRoute(
            path: '/profile',
            name: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),

      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
