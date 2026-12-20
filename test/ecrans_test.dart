import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/cours/cours_screen.dart';
import 'package:gestparc/features/enseignant/appel_screen.dart';
import 'package:gestparc/features/enseignant/cours_enseignant_screen.dart';
import 'package:gestparc/features/enseignant/evaluation_form_screen.dart';
import 'package:gestparc/features/enseignant/evaluations_screen.dart';
import 'package:gestparc/features/enseignant/notes_saisie_screen.dart';
import 'package:gestparc/features/paiements/paiements_screen.dart';

import 'aide.dart';

const bord = {
  'enseignant': {'prenom': 'Awa'},
  'annee': {'id': 1, 'nom': '2026-2027'},
  'periodes': ['Trimestre 1', 'Trimestre 2'],
  'types': {'devoir': 'Devoir', 'examen': 'Examen'},
  'assignments': [
    {'matiere_classe_id': 5, 'classe_id': 1, 'classe_nom': '6e A', 'matiere_id': 2, 'matiere_nom': 'Mathématiques appliquées aux sciences', 'nb_eleves': 2},
  ],
  'stats': {'total_classes': 1, 'total_eleves': 2, 'evaluations_sans_note': 1, 'absences_du_jour': 0},
};
const eleves = [
  {'id': 10, 'nom': 'MBOUMBA', 'prenom': 'Jean', 'matricule': 'A1'},
  {'id': 11, 'nom': 'NZE', 'prenom': 'Marie', 'matricule': 'A2'},
];
Map<String, Object> evaluation(double bareme) => {
      'data': {'id': 7, 'nom': 'Contrôle 1', 'type': 'devoir', 'periode': 'Trimestre 1', 'bareme': bareme, 'coefficient': 1, 'date_evaluation': '2026-12-01', 'notes_count': 1, 'classe': {'nom': '6e A'}, 'matiere': {'nom': 'Maths'}},
      'eleves': [
        {...eleves[0], 'note': 7.5, 'observation': 'Bien'},
        {...eleves[1], 'note': null, 'observation': null},
      ],
    };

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

  testWidgets("l'appel n'envoie que les absents cochés", (t) async {
    final serveur = ServeurSimule({
      'GET enseignant/dashboard': bord,
      'GET enseignant/classes/1/eleves': {'eleves': eleves},
      'GET enseignant/absences': {'data': []},
      'POST enseignant/absences/bulk': (201, {'message': '1 absence enregistrée. Les parents sont prévenus.'}),
    });
    await afficher(t, const AppelScreen(), serveur, hauteur: 900);

    await t.tap(find.text('NZE Marie'));
    await t.pumpAndSettle();
    await t.tap(find.text('Enregistrer 1 absent'));
    await t.pumpAndSettle();

    final envoi = serveur.envois.single.$2 as Map;
    expect(envoi['absences'], [{'eleve_id': 11}]);
    expect(envoi['matiere_id'], 2);
    expect(find.textContaining('Les parents sont prévenus'), findsOneWidget);
    expect(find.text('Cochez les absents'), findsWidgets);
  });

  testWidgets('la saisie des notes refuse au-delà du barème et garde la saisie si le réseau coupe', (t) async {
    final serveur = ServeurSimule({'GET enseignant/evaluations/7': evaluation(10), 'POST enseignant/notes/bulk': {'message': 'Notes enregistrées.'}});
    await afficher(t, const NotesSaisieScreen(id: 7), serveur, hauteur: 1000);
    expect(find.text('7,5'), findsOneWidget);

    await t.enterText(find.byType(TextField).last, '12');
    await t.pumpAndSettle();
    expect(find.text('0 à 10'), findsOneWidget);
    await t.tap(find.text('Enregistrer 1 note'));
    await t.pumpAndSettle();
    expect(serveur.envois, isEmpty);

    await t.enterText(find.byType(TextField).last, '8,25');
    await t.pumpAndSettle();
    serveur.coupe = true;
    await t.tap(find.text('Enregistrer 1 note'));
    await t.pumpAndSettle();
    expect(find.text('8,25'), findsOneWidget);
    expect(find.text('Enregistrer 1 note'), findsOneWidget);

    serveur.coupe = false;
    await t.tap(find.text('Enregistrer 1 note'));
    await t.pumpAndSettle();
    expect((serveur.envois.last.$2 as Map)['notes'], [{'eleve_id': 11, 'note': 8.25, 'observation': null}]);
    expect(find.text('Tout est enregistré'), findsOneWidget);
  });

  testWidgets("une évaluation incomplète n'est pas envoyée", (t) async {
    final serveur = ServeurSimule({'GET enseignant/dashboard': bord});
    await afficher(t, const EvaluationFormScreen(), serveur, hauteur: 1100);
    await t.tap(find.text('Enregistrer'));
    await t.pumpAndSettle();
    expect(find.text('Choisissez la classe'), findsOneWidget);
    expect(find.text('Donnez un nom'), findsOneWidget);
    expect(serveur.envois, isEmpty);
  });

  testWidgets('modifier une évaluation reprend ses valeurs', (t) async {
    final serveur = ServeurSimule({'GET enseignant/dashboard': bord, 'GET enseignant/evaluations/7': evaluation(40), 'PUT enseignant/evaluations/7': (422, {'message': 'x', 'errors': {'bareme': ['Le barème ne peut pas être plus bas.']}})});
    await afficher(t, const EvaluationFormScreen(id: 7), serveur, hauteur: 1100);
    expect(find.text('Contrôle 1'), findsOneWidget);
    await t.tap(find.text('Enregistrer'));
    await t.pumpAndSettle();
    expect((serveur.envois.single.$2 as Map)['bareme'], 40);
    expect(find.text('Le barème ne peut pas être plus bas.'), findsOneWidget);
  });

  testWidgets('listes de l\'enseignant sur petit écran', (t) async {
    await afficher(t, const EvaluationsScreen(), ServeurSimule({'GET enseignant/evaluations': {'data': [evaluation(20)['data']], 'meta': {'last_page': 1}}}));
    expect(find.text('1 note'), findsOneWidget);

    final cours = {
      'affectations': [{'matiere': {'id': 2, 'nom': 'Maths'}, 'classes': [{'id': 1, 'nom': '6e A'}]}],
      'taille_max': 20971520,
      'cours': [{'id': 1, 'titre': 'Un titre de cours particulièrement long pour un petit écran', 'matiere': 'Maths', 'classes': ['6e A', '6e B'], 'chapitre': null, 'periode': null, 'etat': 'masque', 'etat_libelle': "Masqué par l'administration", 'publie_le': null, 'taille': 1000, 'lecteurs': 3}],
    };
    await afficher(t, const CoursEnseignantScreen(), ServeurSimule({'GET enseignant/cours': cours}));
    expect(find.text('3 lecteurs'), findsOneWidget);

    final depot = ServeurSimule({'GET enseignant/cours': cours});
    await afficher(t, const CoursDepotScreen(), depot, hauteur: 1000);
    expect(find.textContaining('20,0 Mo maximum'), findsOneWidget);
    await t.tap(find.text('Publier maintenant'));
    await t.pumpAndSettle();
    expect(find.text('Choisissez la matière'), findsOneWidget);
    expect(depot.envois, isEmpty);
  });
}
