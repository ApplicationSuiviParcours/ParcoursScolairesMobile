import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:gestparc/core/network/dio_client.dart';

/// Erreur dont le message peut être montré tel quel à l'utilisateur.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Phrase claire pour n'importe quelle erreur d'appel au serveur.
String messageErreur(Object erreur) {
  if (erreur is ApiException) return erreur.message;
  if (erreur is! DioException) return 'Une erreur est survenue. Réessayez.';

  final reponse = erreur.response;
  if (reponse == null) return 'Connexion au serveur impossible. Vérifiez votre accès à Internet, puis réessayez.';

  final donnees = reponse.data;
  if (donnees is Map) {
    final erreurs = donnees['errors'];
    if (erreurs is Map && erreurs.isNotEmpty) {
      final premiere = erreurs.values.first;
      return (premiere is List ? premiere.first : premiere).toString();
    }
    final message = donnees['message'];
    if ((reponse.statusCode ?? 500) < 500 && message is String && message.isNotEmpty && !message.contains(r'\')) return message;
  }

  return switch (reponse.statusCode) {
    401 => 'Votre session a expiré. Reconnectez-vous.',
    403 => "Vous n'avez pas accès à cette information.",
    404 => 'Information introuvable.',
    413 => 'Ce fichier est trop lourd pour le serveur.',
    _ => 'Le serveur rencontre un problème. Réessayez dans un instant.',
  };
}

/// Appels au serveur qui ne lèvent que des [ApiException].
class Api {
  final DioClient _client;
  Api(this._client);

  Future<Map<String, dynamic>> get(String chemin, [Map<String, dynamic> parametres = const {}]) =>
      _appel(() => _client.dio.get(chemin, queryParameters: parametres));

  Future<Map<String, dynamic>> post(String chemin, Object donnees, {ProgressCallback? progression}) =>
      _appel(() => _client.dio.post(chemin, data: donnees, onSendProgress: progression,
          options: donnees is FormData ? Options(contentType: 'multipart/form-data', sendTimeout: const Duration(minutes: 5)) : null));

  Future<Map<String, dynamic>> put(String chemin, Object donnees) => _appel(() => _client.dio.put(chemin, data: donnees));

  Future<Map<String, dynamic>> delete(String chemin) => _appel(() => _client.dio.delete(chemin));

  Future<Uint8List> fichier(String chemin) async {
    try {
      final reponse = await _client.dio.get<List<int>>(chemin,
          options: Options(responseType: ResponseType.bytes, receiveTimeout: const Duration(minutes: 5), headers: {'Accept': 'application/pdf, application/json'}));
      return Uint8List.fromList(reponse.data ?? const []);
    } on DioException catch (e) {
      throw ApiException(messageErreur(e));
    }
  }

  Future<Map<String, dynamic>> _appel(Future<Response<dynamic>> Function() requete) async {
    try {
      final donnees = (await requete()).data;
      return donnees is Map ? Map<String, dynamic>.from(donnees) : throw const ApiException('Réponse inattendue du serveur.');
    } on DioException catch (e) {
      throw ApiException(messageErreur(e));
    }
  }
}
