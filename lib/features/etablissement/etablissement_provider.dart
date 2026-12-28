import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';

/// Identité de l'école de l'utilisateur connecté (nom, sigle, logo, couleur).
class EtablissementProvider extends ChangeNotifier {
  static const _cleCouleurs = 'couleurs_ecole';
  final Api _api;
  final AuthProvider _auth;
  Map<String, dynamic>? _ecole;
  Uint8List? _logo;
  bool _connecte = false;
  // Couleur de la dernière école connue : l'application la reprend dès l'ouverture, même sans réseau.
  Color _claire = AppTheme.couleurClaire;
  Color _sombre = AppTheme.couleurSombre;

  EtablissementProvider(this._api, this._auth) {
    _auth.addListener(_suivreConnexion);
    _suivreConnexion();
    _lireCouleurs();
  }

  /// Nuance des boutons (600) et nuance des textes en mode sombre (400).
  Color get couleurClaire => _claire;
  Color get couleurSombre => _sombre;

  static Color? _couleur(Object? hex) {
    final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch('${hex ?? ''}');
    return m == null ? null : Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
  }

  Future<void> _lireCouleurs() async {
    try {
      final enregistrees = (await SharedPreferences.getInstance()).getStringList(_cleCouleurs);
      if (enregistrees != null && enregistrees.length == 2) _appliquer(enregistrees[0], enregistrees[1]);
    } catch (_) {}
  }

  bool _appliquer(Object? claire, Object? sombre) {
    final c = _couleur(claire), s = _couleur(sombre);
    if (c == null || s == null || (c == _claire && s == _sombre)) return false;
    _claire = c;
    _sombre = s;
    notifyListeners();
    return true;
  }

  String? get nom => _ecole?['nom'];
  String? get devise => _ecole?['devise'];
  Uint8List? get logo => _logo;

  void _suivreConnexion() {
    final connecte = _auth.status == AuthState.authenticated;
    if (connecte == _connecte) return;
    _connecte = connecte;
    _ecole = null;
    _logo = null;
    notifyListeners();
    if (connecte) _charger();
  }

  Future<void> _charger() async {
    try {
      final ecole = await _api.get('etablissement');
      if (!_connecte) return;
      _ecole = ecole;
      final logo = ecole['logo'];
      // Un logo SVG ne peut pas être affiché par Flutter sans outil supplémentaire.
      if (logo is String && logo.contains(',') && !logo.contains('svg')) _logo = base64Decode(logo.split(',').last);
      notifyListeners();
      final couleurs = ecole['couleurs'];
      if (couleurs is Map && _appliquer(couleurs['claire'], couleurs['sombre'])) {
        await (await SharedPreferences.getInstance()).setStringList(_cleCouleurs, ['${couleurs['claire']}', '${couleurs['sombre']}']);
      }
    } catch (_) {
      // Sans réseau, l'application garde simplement son nom habituel.
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_suivreConnexion);
    super.dispose();
  }
}
