import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/network/dio_client.dart';
import 'package:gestparc/features/eleve/providers/eleve_provider.dart';
import 'package:gestparc/features/eleve/screens/parcours_screen.dart';
import 'package:gestparc/features/eleve/services/eleve_service.dart';
import 'package:provider/provider.dart';

import 'aide.dart';

Map<String, Object?> annee({required String nom, int? id, bool interne = true, String? decision, String? libelle, double? moyenne, bool certificat = false, Map<String, Object?>? periodes, String? ecole}) => {
      'interne': interne,
      'ecole': ecole ?? 'Lycée Test',
      'ville': interne ? null : 'Pointe-Noire',
      'annee_scolaire': {'id': id, 'nom': nom},
      'classe': {'id': id, 'nom': interne ? '6ème A' : 'CM2', 'niveau': null},
      'cycle': interne ? 'Collège' : 'Primaire',
      'est_redoublant': decision == 'redouble',
      'moyenne_annuelle': moyenne,
      'decision': decision,
      'decision_libelle': libelle,
      'decision_motif': decision == 'redouble' ? 'Conseil de classe' : null,
      'certificat_disponible': certificat,
      'trimestres': periodes ?? <String, Object?>{},
    };

void main() {
  testWidgets('le parcours montre la décision de l’école, les années ailleurs et le seuil', (t) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'), (_) async => null);
    t.view.physicalSize = const Size(360, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final serveur = ServeurSimule({
      'GET eleve/parcours': {
        'eleve': {'id': 1, 'nom_complet': 'Awa Nkouka'},
        'seuil': 12,
        'stats': {'nombre_annees': 3, 'moyenne_globale': 11.5, 'total_bulletins': 4},
        'historique': [
          annee(nom: '2026-2027', id: 2, decision: 'admis', libelle: 'Admis en classe supérieure', moyenne: 13, certificat: true,
              periodes: {'Semestre 1': {'moyenne': 12.5, 'rang': 2, 'effectif': 30}, 'Semestre 2': {'moyenne': 13.5, 'rang': 1, 'effectif': 30}}),
          annee(nom: '2025-2026', id: 1, decision: 'redouble', libelle: 'Redouble', moyenne: 10, periodes: {'Semestre 1': null, 'Semestre 2': {'moyenne': 10, 'rang': 20, 'effectif': 30}}),
          annee(nom: '2024-2025', interne: false, ecole: 'École Saint-Pierre', decision: 'admis', libelle: 'Admis en classe supérieure', moyenne: 14),
        ],
      },
    });
    final client = DioClient()..dio.httpClientAdapter = serveur;

    await t.pumpWidget(MultiProvider(
      providers: [
        Provider<Api>.value(value: Api(client)),
        ChangeNotifierProvider(create: (_) => EleveProvider(EleveService(client))),
      ],
      child: const MaterialApp(home: ParcoursScreen()),
    ));
    await t.pumpAndSettle();

    expect(find.text('Redouble'), findsOneWidget);
    expect(find.text('Conseil de classe'), findsOneWidget);
    expect(find.text('Admis en classe supérieure'), findsNWidgets(2));
    expect(find.textContaining('Autre établissement : École Saint-Pierre'), findsOneWidget);
    expect(find.text('Moyenne de passage : 12/20'), findsOneWidget);
    expect(find.text('Semestre 1'), findsWidgets);
    expect(find.text('Trimestre 3'), findsNothing);
    // Certificat seulement pour l'année admise, et pas de notes/absences pour l'année faite ailleurs
    expect(find.text('Certificat de réussite'), findsOneWidget);
    expect(find.text('Notes'), findsNWidgets(2));
    expect(find.byTooltip('Livret de parcours (PDF)'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
