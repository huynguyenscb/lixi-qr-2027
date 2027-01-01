import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lixi_qr_2027/core/models/card_project.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _projectsKey = 'saved_card_projects_v1';
  static const String _lastQrConfigKey = 'last_qr_config_v1';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  Future<List<CardProject>> loadProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_projectsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => CardProject.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.updatedAtIso.compareTo(a.updatedAtIso));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveProject(CardProject project) async {
    final projects = await loadProjects();
    final idx = projects.indexWhere((p) => p.id == project.id);
    if (idx >= 0) {
      projects[idx] = project;
    } else {
      projects.insert(0, project);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _projectsKey,
      jsonEncode(projects.map((p) => p.toJson()).toList()),
    );
  }

  Future<void> deleteProject(String id) async {
    final projects = await loadProjects();
    projects.removeWhere((p) => p.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _projectsKey,
      jsonEncode(projects.map((p) => p.toJson()).toList()),
    );
  }

  Future<void> saveLastQrConfig(QrConfig config) async {
    await _secureStorage.write(
      key: _lastQrConfigKey,
      value: jsonEncode(config.toJson()),
    );
  }

  Future<QrConfig?> loadLastQrConfig() async {
    try {
      final raw = await _secureStorage.read(key: _lastQrConfigKey);
      if (raw == null || raw.isEmpty) return null;
      return QrConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

final savedProjectsProvider = FutureProvider<List<CardProject>>((ref) {
  return ref.watch(storageServiceProvider).loadProjects();
});
