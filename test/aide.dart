import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/network/dio_client.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Serveur simulé : répond par « MÉTHODE chemin » et garde les envois reçus.
class ServeurSimule implements HttpClientAdapter {
  final Map<String, Object> reponses;
  final List<(String, Object?)> envois = [];
  bool coupe = false;

  ServeurSimule(this.reponses);

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? corps, Future<void>? annulation) async {
    if (coupe) throw DioException.connectionError(requestOptions: o, reason: 'coupé');
    final cle = '${o.method} ${o.path}';
    if (o.method != 'GET') envois.add((cle, o.data));
    final r = reponses[cle];
    if (r == null) return ResponseBody.fromString('{"message":"Absent du test : $cle"}', 404, headers: _json);
    if (r is (int, Object)) return ResponseBody.fromString(jsonEncode(r.$2), r.$1, headers: _json);
    return ResponseBody.fromString(jsonEncode(r), 200, headers: _json);
  }

  static const _json = {Headers.contentTypeHeader: ['application/json']};

  @override
  void close({bool force = false}) {}
}

/// Affiche un écran sur un petit téléphone (360 × 640), relié au serveur simulé.
Future<void> afficher(WidgetTester tester, Widget ecran, ServeurSimule serveur, {Map<String, Widget> autres = const {}, double hauteur = 640}) async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'), (_) async => null);
  tester.view.physicalSize = Size(360, hauteur);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final client = DioClient()..dio.httpClientAdapter = serveur;

  await tester.pumpWidget(Provider<Api>.value(
    value: Api(client),
    child: MaterialApp.router(
      routerConfig: GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => ecran),
        for (final a in autres.entries) GoRoute(path: a.key, builder: (_, __) => a.value),
      ]),
    ),
  ));
  await tester.pumpAndSettle();
}
