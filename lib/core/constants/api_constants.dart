import 'package:flutter/foundation.dart';

class ApiConstants {
  /// Serveur choisi à la compilation, prioritaire : --dart-define=API_URL=http://…/api/
  static const String _serveurImpose = String.fromEnvironment('API_URL');

  /// Site en ligne : utilisé par les APK de distribution (flutter build apk --release).
  static const String productionUrl = 'https://gestparc.itmaster-africa.com/api/';

  /// Ordinateur de développement sur le Wi-Fi : utilisé pendant les essais (flutter run).
  /// Le téléphone (ou l'émulateur) et l'ordinateur doivent être sur le même réseau,
  /// et le serveur lancé avec : php artisan serve --host=0.0.0.0 --port=8000
  /// Si l'adresse de l'ordinateur change (commande : hostname -I), mettez-la à jour ici.
  static const String localUrl = 'http://192.168.1.79:8000/api/';

  /// Adresse de l'API : imposée, sinon l'ordinateur pendant les essais, sinon le site en ligne.
  static String get baseUrl {
    if (_serveurImpose.isNotEmpty) return _serveurImpose;
    return kReleaseMode ? productionUrl : localUrl;
  }

  // Auth endpoints
  static const String login = 'login';
  static const String identifierCarte = 'carte/identifier';
  static const String logout = 'logout';
  static const String user = 'user';
  static const String changePassword = 'change-password';

  // Role specific base endpoints
  static const String elevePrefix = 'eleve';
  static const String parentPrefix = 'parent';
}
