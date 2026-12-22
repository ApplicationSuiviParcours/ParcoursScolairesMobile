import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/features/eleve/services/eleve_service.dart';

class EleveProvider extends ChangeNotifier {
  final EleveService _eleveService;

  EleveProvider(this._eleveService);

  bool _isLoading = false;
  Map<String, dynamic>? _dashboardData;
  List<dynamic> _notes = [];
  List<dynamic> _absences = [];
  List<dynamic> _bulletins = [];
  List<dynamic> _parcours = [];
  String? _error;

  bool get isLoading => _isLoading;
  Map<String, dynamic>? get dashboardData => _dashboardData;
  List<dynamic> get notes => _notes;
  List<dynamic> get absences => _absences;
  List<dynamic> get bulletins => _bulletins;

  /// Message de l'école quand des bulletins sont cachés pour frais en retard.
  String? _blocageBulletins;
  String? get blocageBulletins => _blocageBulletins;
  List<dynamic> get parcours => _parcours;
  String? get error => _error;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _eleveService.getDashboardData();
      _dashboardData = data;
      _isLoading = false;
    } catch (e) {
      _error = messageErreur(e);
      _isLoading = false;
    }
    notifyListeners();
  }

  Map<String, dynamic>? _noteStats;
  Map<String, dynamic>? get noteStats => _noteStats;

  Future<void> loadNotes({int? childId, int? anneeScolaireId}) async {
    _isLoading = true;
    _error = null;
    _noteStats = null;
    notifyListeners();

    try {
      final data = await _eleveService.getNotes(childId: childId, anneeScolaireId: anneeScolaireId);
      if (data is List) {
        _notes = data;
        _noteStats = null;
      } else if (data is Map) {
        _notes = data['notes'] ?? data['data'] ?? [];
        _noteStats = data['stats'];
      } else {
        _notes = [];
        _noteStats = null;
      }
      _isLoading = false;
    } catch (e) {
      _error = messageErreur(e);
      _isLoading = false;
    }
    notifyListeners();
  }

  Future<void> loadAbsences({int? childId, int? anneeScolaireId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _eleveService.getAbsences(childId: childId, anneeScolaireId: anneeScolaireId);
      if (data is List) {
        _absences = data;
      } else if (data is Map) {
        _absences = data['absences'] ?? data['data'] ?? [];
      } else {
        _absences = [];
      }
      _isLoading = false;
    } catch (e) {
      _error = messageErreur(e);
      _isLoading = false;
    }
    notifyListeners();
  }

  Future<void> justifyAbsence(int absenceId, String motif, {int? childId}) async {
    try {
      await _eleveService.justifyAbsence(absenceId, motif, childId: childId);
      final index = _absences.indexWhere((a) => a['id'] == absenceId);
      if (index != -1) {
        _absences[index]['justifiee'] = true;
        _absences[index]['motif'] = motif;
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> loadBulletins({int? childId, int? anneeScolaireId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _eleveService.getBulletins(childId: childId, anneeScolaireId: anneeScolaireId);
      _blocageBulletins = data is Map ? data['blocage'] as String? : null;
      if (data is List) {
        _bulletins = data;
      } else if (data is Map) {
        _bulletins = data['bulletins'] ?? data['data'] ?? [];
      } else {
        _bulletins = [];
      }
      _isLoading = false;
    } catch (e) {
      _error = messageErreur(e);
      _isLoading = false;
    }
    notifyListeners();
  }

  Future<void> loadParcours({int? childId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _eleveService.getParcours(childId: childId);
      if (data is Map) {
        _parcours = data['historique'] ?? [];
        // On peut aussi stocker les stats du parcours dans le dashboardData ou un autre état
        _dashboardData = {
          ...?_dashboardData,
          'statsParcours': data['stats'] ?? data['statsParcours'],
          'eleveParcours': data['eleve'],
          'seuilParcours': data['seuil'] ?? 10
        };
      } else {
        _parcours = [];
      }
      _isLoading = false;
    } catch (e) {
      _error = messageErreur(e);
      _isLoading = false;
    }
    notifyListeners();
  }

  Future<void> loadEmploi({int? childId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final endpoint = childId != null ? 'parent/eleve/$childId/emploi-du-temps' : 'eleve/emploi-du-temps';
      final response = await _eleveService.dioClient.dio.get(endpoint);
      final data = response.data;
      
      List<dynamic> emploiList = [];
      if (data is List) {
        emploiList = data;
      } else if (data is Map) {
        emploiList = data['emploi'] ?? data['data'] ?? [];
      }
      
      _dashboardData = {...?_dashboardData, 'emploi': emploiList};
      _isLoading = false;
    } catch (e) {
      _error = messageErreur(e);
      _isLoading = false;
    }
    notifyListeners();
  }

  Future<List<dynamic>> loadAgenda() async {
    try {
      return await _eleveService.getAgenda();
    } catch (e) {
      _error = messageErreur(e);
      return [];
    }
  }

  Future<Map<String, dynamic>> getBulletinDetail(int id, {int? childId}) async {
    return await _eleveService.getBulletinDetail(id, childId: childId);
  }

  Future<List<int>?> downloadCertificate(int anneeId, {int? childId}) async {
    try {
      return await _eleveService.downloadCertificate(anneeId, childId: childId);
    } catch (e) {
      _error = messageErreur(e);
      notifyListeners();
      return null;
    }
  }
}
