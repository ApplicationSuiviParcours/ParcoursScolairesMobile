import 'package:dio/dio.dart';
import 'package:gestparc/core/constants/api_constants.dart';
import 'package:gestparc/core/network/dio_client.dart';

class AuthService {
  final DioClient _dioClient;

  AuthService(this._dioClient);

  /// Élève avec sa carte scolaire : le QR code suffit.
  Future<Map<String, dynamic>> connexionCarte(String carte) => _envoyer(ApiConstants.login, {'role': 'eleve', 'carte': carte});

  /// Élève sans sa carte : matricule et date de naissance (AAAA-MM-JJ).
  Future<Map<String, dynamic>> connexionEleve(String matricule, String dateNaissance) =>
      _envoyer(ApiConstants.login, {'role': 'eleve', 'matricule': matricule, 'date_naissance': dateNaissance});

  /// Parent : numéro de téléphone et mot de passe.
  Future<Map<String, dynamic>> connexionParent(String telephone, String password) =>
      _envoyer(ApiConstants.login, {'role': 'parent', 'telephone': telephone, 'password': password});

  /// Carte scolaire scannée : à qui elle appartient (prénom, nom, classe, école).
  Future<Map<String, dynamic>> identifierCarte(String carte) => _envoyer(ApiConstants.identifierCarte, {'carte': carte});

  Future<Map<String, dynamic>> _envoyer(String chemin, Map<String, dynamic> donnees) async {
    try {
      final response = await _dioClient.dio.post(chemin, data: donnees);
      return response.data;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['errors'] is Map) {
        throw Exception((data['errors'] as Map).values.first[0]);
      }
      if (data is Map && data['message'] is String) throw Exception(data['message']);
      throw Exception('Erreur de connexion au serveur. Vérifiez votre connexion internet.');
    }
  }

  Future<Map<String, dynamic>> changePassword(String current, String password) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.changePassword,
        data: {
          'current_password': current,
          'password': password,
          'password_confirmation': password,
        },
      );
      return response.data;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['errors'] is Map) {
        throw Exception((data['errors'] as Map).values.first[0]);
      }
      throw Exception('Impossible de changer le mot de passe. Vérifiez votre connexion.');
    }
  }

  Future<void> logout() async {
    try {
      await _dioClient.dio.post(ApiConstants.logout);
    } catch (e) {
      // Ignorer l'erreur, le token sera de toute façon supprimé du stockage local
    }
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final response = await _dioClient.dio.get(ApiConstants.user);
      return response.data;
    } catch (e) {
      throw Exception('Impossible de récupérer le profil utilisateur');
    }
  }
}
