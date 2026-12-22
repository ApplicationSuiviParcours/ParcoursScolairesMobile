import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/network/dio_client.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/auth/screens/login_screen.dart';
import 'package:gestparc/features/auth/services/auth_service.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/features/eleve/screens/bulletins_screen.dart';
import 'package:gestparc/features/eleve/services/eleve_service.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';
import 'package:gestparc/features/notifications/screens/notification_screen.dart';
import 'package:gestparc/features/notifications/services/notification_service.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'aide.dart';

/// Écran de l'application relié au serveur simulé, avec tous les fournisseurs, sur un petit téléphone.
Future<void> monter(WidgetTester t, Widget ecran, ServeurSimule serveur, {Map<String, Widget> autres = const {}}) async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'), (_) async => null);
  t.view.physicalSize = const Size(360, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final client = DioClient()..dio.httpClientAdapter = serveur;

  await t.pumpWidget(MultiProvider(
    providers: [
      Provider<Api>.value(value: Api(client)),
      ChangeNotifierProvider(create: (_) => AuthProvider(AuthService(client))),
      ChangeNotifierProvider(create: (_) => EleveProvider(EleveService(client))),
      ChangeNotifierProvider(create: (_) => NotificationProvider(NotificationService(client))),
    ],
    child: MaterialApp.router(
      routerConfig: GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => ecran),
        for (final a in autres.entries) GoRoute(path: a.key, builder: (_, __) => a.value),
      ]),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('les bulletins cachés pour retard de paiement sont expliqués', (t) async {
    await monter(t, const BulletinsScreen(childId: 3), ServeurSimule({
      'GET parent/eleve/3/bulletins': {'data': [], 'blocage': 'Des frais de scolarité sont en retard : les bulletins de l’année concernée seront visibles une fois la situation réglée.'},
    }));

    expect(find.textContaining('frais de scolarité sont en retard'), findsOneWidget);
    expect(find.text('Bulletins'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('mot de passe oublié : envoi de l’adresse et réponse du serveur', (t) async {
    final serveur = ServeurSimule({'POST mot-de-passe-oublie': {'message': 'Si cette adresse est enregistrée, un lien vient d’être envoyé.'}});
    await monter(t, const LoginScreen(), serveur);

    await t.tap(find.text('Mot de passe oublié ?'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Adresse e-mail'), 'maman@famille.test');
    await t.tap(find.text('Envoyer'));
    await t.pumpAndSettle();

    expect(serveur.envois.single.$1, 'POST mot-de-passe-oublie');
    expect((serveur.envois.single.$2 as Map)['email'], 'maman@famille.test');
    expect(find.textContaining('un lien vient d’être envoyé'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('une notification ouvre l’écran concerné', (t) async {
    await monter(
      t,
      const NotificationScreen(),
      ServeurSimule({
        'GET notifications': {'data': [
          {'id': 1, 'title': 'Bulletin disponible', 'message': 'Le bulletin de Awa est disponible.', 'link': '/parent/enfant/3/bulletins', 'read_at': null, 'created_at': '2026-12-18T09:00:00Z'},
        ]},
        'POST notifications/1/read': {'ok': true},
      }),
      autres: {'/parent/enfant/3/bulletins': const Scaffold(body: Text('ÉCRAN BULLETINS'))},
    );

    expect(find.text('18/12/2026'), findsOneWidget);
    await t.tap(find.text('Bulletin disponible'));
    await t.pumpAndSettle();
    expect(find.text('ÉCRAN BULLETINS'), findsOneWidget);
  });
}
