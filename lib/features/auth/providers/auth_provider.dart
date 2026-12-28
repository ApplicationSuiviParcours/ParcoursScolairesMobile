import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gestparc/core/config/application.dart';
import 'package:gestparc/features/auth/services/auth_service.dart';

enum AuthState { initial, unauthenticated, authenticating, authenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  
  AuthState _status = AuthState.initial;
  Map<String, dynamic>? _user;
  String? _role;
  /// Matricule (élève) ou numéro de téléphone (parent) gardé avec « Se souvenir de moi ».
  String? _savedMatricule;

  AuthProvider(this._authService) {
    _checkAuthStatus();
  }

  AuthState get status => _status;
  Map<String, dynamic>? get user => _user;
  String? get role => _role;
  String? get savedMatricule => _savedMatricule;

  /// Vrai tant que l'utilisateur n'a pas remplacé son mot de passe provisoire.
  /// L'élève n'a pas de mot de passe : seul le parent est concerné.
  bool get mustChangePassword => _role == 'parent' && _user?['must_change_password'] == true;

  Future<void> changePassword(String current, String password) async {
    final data = await _authService.changePassword(current, password);
    _user = data['user'];
    notifyListeners();
  }

  Future<void> _checkAuthStatus() async {
    final token = await _secureStorage.read(key: 'auth_token');
    final savedRole = await _secureStorage.read(key: 'user_role');
    _savedMatricule = await _secureStorage.read(key: 'saved_matricule');
    
    // Un compte d'un autre profil ne s'ouvre pas dans cette application
    if (token != null && savedRole != null && savedRole != Application.actuelle.role) {
      await _secureStorage.delete(key: 'auth_token');
      await _secureStorage.delete(key: 'user_role');
      _status = AuthState.unauthenticated;
    } else if (token != null && savedRole != null) {
      _role = savedRole;
      _status = AuthState.authenticated;
      
      // Optionally fetch latest user profile
      try {
        final userData = await _authService.getUserProfile();
        _user = userData['user'];
      } catch (e) {
        // Keeping the status as authenticated if network fails but token exists
        // Sur un 401, DioClient a supprimé le jeton : il faut se reconnecter.
        if (await _secureStorage.read(key: 'auth_token') == null) {
          _role = null;
          _status = AuthState.unauthenticated;
        }
      }
    } else {
      _status = AuthState.unauthenticated;
    }
    notifyListeners();
  }

  /// Élève : le QR code de sa carte suffit. L'identifiant gardé n'est pas touché.
  Future<bool> connexionCarte(String carte) => _connecter(() => _authService.connexionCarte(carte));

  /// Élève sans sa carte : matricule et date de naissance (AAAA-MM-JJ).
  Future<bool> connexionEleve(String matricule, String dateNaissance, {bool remember = false}) =>
      _connecter(() => _authService.connexionEleve(matricule, dateNaissance), matricule: matricule, remember: remember);

  /// Parent : numéro de téléphone et mot de passe.
  Future<bool> connexionParent(String telephone, String password, {bool remember = false}) =>
      _connecter(() => _authService.connexionParent(telephone, password), matricule: telephone, remember: remember);

  Future<Map<String, dynamic>> identifierCarte(String carte) => _authService.identifierCarte(carte);

  Future<bool> _connecter(Future<Map<String, dynamic>> Function() appel, {String? matricule, bool remember = false}) async {
    _status = AuthState.authenticating;
    notifyListeners();

    try {
      final data = await appel();
      
      final token = data['token'];
      _user = data['user'];
      
      // Extract role from UserResource returned by the API
      _role = '${_user?['role'] ?? Application.actuelle.role}';

      await _secureStorage.write(key: 'auth_token', value: token);
      await _secureStorage.write(key: 'user_role', value: _role);

      if (matricule != null && remember) {
        await _secureStorage.write(key: 'saved_matricule', value: matricule);
        _savedMatricule = matricule;
      } else if (matricule != null) {
        await _secureStorage.delete(key: 'saved_matricule');
        _savedMatricule = null;
      }

      _status = AuthState.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _status = AuthState.unauthenticated;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    _status = AuthState.authenticating;
    notifyListeners();
    
    try {
      await _authService.logout();
    } finally {
      await _secureStorage.delete(key: 'auth_token');
      await _secureStorage.delete(key: 'user_role');
      _user = null;
      _role = null;
      _status = AuthState.unauthenticated;
      notifyListeners();
    }
  }
}
