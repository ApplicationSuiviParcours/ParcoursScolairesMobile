import 'package:flutter/services.dart' show appFlavor;

/// Les deux applications construites à partir de ce code :
/// `flutter build apk --flavor eleve` et `flutter build apk --flavor parent`.
enum Application {
  eleve("GEST'PARC Élèves", 'Suivi de ma scolarité'),
  parent("GEST'PARC Parents", 'Suivi de la scolarité de mes enfants');

  final String nom;
  final String devise;
  const Application(this.nom, this.devise);

  /// Rôle du compte attendu par cette application, tel que l'API le nomme.
  String get role => name;

  /// Page d'accueil après la connexion.
  String get accueil => '/$name';

  /// L'application en cours, d'après la variante Android ; les tests peuvent la changer.
  static Application actuelle = appFlavor == 'parent' ? Application.parent : Application.eleve;
}
