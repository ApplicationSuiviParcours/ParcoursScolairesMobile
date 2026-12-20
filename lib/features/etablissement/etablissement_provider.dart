import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';

/// Identité de l'école de l'utilisateur connecté (nom, sigle, logo).
class EtablissementProvider extends ChangeNotifier {
  final Api _api;
  final AuthProvider _auth;
  Map<String, dynamic>? _ecole;
  Uint8List? _logo;
  bool _connecte = false;

  EtablissementProvider(this._api, this._auth) {
    _auth.addListener(_suivreConnexion);
    _suivreConnexion();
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
