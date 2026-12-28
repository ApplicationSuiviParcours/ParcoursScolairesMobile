import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/cours/cours_screen.dart';
import 'package:gestparc/features/paiements/paiements_screen.dart';

import 'aide.dart';

void main() {
  test('montants, notes et tailles à la française', () {
    expect(montant(1250000, 'FCFA'), '1\u202f250\u202f000 FCFA');
    expect(montant('500.00', 'FCFA'), '500 FCFA');
    expect([note(12), note(12.5), note(10.25), note(20)], ['12', '12,5', '10,25', '20']);
    expect(taille(2 * 1048576), '2,0 Mo');
  });

  testWidgets('les paiements montrent le reste, le retard et le blocage des bulletins', (t) async {
    final serveur = ServeurSimule({
      'GET parent/eleve/3/paiements': {
        'annee': {'id': 1, 'nom': '2026-2027'},
        'annees': [{'id': 1, 'nom': '2026-2027'}, {'id': 2, 'nom': '2025-2026'}],
        'monnaie': 'FCFA',
        'bulletins_bloques': true,
        'totaux': {'du': 150000, 'paye': 50000, 'reste': 100000, 'retard': 25000, 'avance': 0, 'reduction': 0},
        'frais': [{'id': 1, 'libelle': 'Scolarité, deuxième tranche du premier trimestre', 'montant': 75000, 'paye': 50000, 'reste': 25000, 'date_limite': '2026-11-30', 'statut': 'retard', 'statut_libelle': 'En retard', 'jours_de_retard': 20}],
        'paiements': [{'id': 9, 'numero': 'R-2026-0001', 'date': '2026-10-02', 'montant': 50000, 'mode': 'Espèces', 'statut': 'valide', 'detail': []}],
      },
    });
    await afficher(t, const PaiementsScreen(childId: 3), serveur, hauteur: 1400);

    expect(find.text(montant(100000, 'FCFA')), findsOneWidget);
    expect(find.textContaining('20 jours de retard'), findsOneWidget);
    expect(find.textContaining('les bulletins de cette année seront visibles'), findsOneWidget);
    expect(find.text('Voir le reçu'), findsOneWidget);
  });

  testWidgets('sans réseau, le message est clair et « Réessayer » recharge', (t) async {
    final serveur = ServeurSimule({'GET eleve/cours': {'cours': []}})..coupe = true;
    await afficher(t, const CoursScreen(), serveur);
    expect(find.textContaining('Connexion au serveur impossible'), findsOneWidget);

    serveur.coupe = false;
    await t.tap(find.text('Réessayer'));
    await t.pumpAndSettle();
    expect(find.textContaining("Aucun cours n'est encore publié"), findsOneWidget);
  });

  testWidgets('les cours se filtrent par matière et par recherche', (t) async {
    cours(int id, String titre, int m, String nom) => {'id': id, 'titre': titre, 'description': null, 'periode': null, 'matiere': {'id': m, 'nom': nom}, 'chapitre': null, 'enseignant': 'A. B', 'publie_le': '2026-12-01T08:00:00Z', 'fichier_nom': 'x.pdf', 'taille': 5000};
    await afficher(t, const CoursScreen(), ServeurSimule({'GET eleve/cours': {'cours': [cours(1, 'Fractions', 1, 'Maths'), cours(2, 'La Révolution', 2, 'Histoire')]}}), hauteur: 1000);

    await t.tap(find.widgetWithText(ChoiceChip, 'Histoire'));
    await t.pumpAndSettle();
    expect(find.text('Fractions'), findsNothing);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.textContaining('Aucun cours ne correspond'), findsOneWidget);
  });
}
