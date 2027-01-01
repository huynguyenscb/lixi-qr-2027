import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lixi_qr_2027/core/models/bank_account_profile.dart';
import 'package:lixi_qr_2027/core/models/card_project.dart';
import 'package:lixi_qr_2027/core/models/lixi_ledger_entry.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _projectsKey = 'saved_card_projects_v1';
  static const String _lastQrConfigKey = 'last_qr_config_v1';
  static const String _bankProfilesKey = 'bank_profiles_v1';
  static const String _ledgerKey = 'lixi_ledger_v1';
  static const String _favoriteWishesKey = 'favorite_wishes_v1';
  static const String _regionKey = 'tet_region_v1';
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

  // --- Multi-account bank profiles ---
  Future<List<BankAccountProfile>> loadBankProfiles() async {
    try {
      final raw = await _secureStorage.read(key: _bankProfilesKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => BankAccountProfile.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveBankProfile(BankAccountProfile profile) async {
    final list = await loadBankProfiles();
    final normalized = profile.isDefault
        ? list.map((p) => p.copyWith(isDefault: false)).toList()
        : [...list];
    final idx = normalized.indexWhere((p) => p.id == profile.id);
    if (idx >= 0) {
      normalized[idx] = profile;
    } else {
      normalized.add(
        normalized.isEmpty ? profile.copyWith(isDefault: true) : profile,
      );
    }
    await _secureStorage.write(
      key: _bankProfilesKey,
      value: jsonEncode(normalized.map((p) => p.toJson()).toList()),
    );
  }

  Future<void> deleteBankProfile(String id) async {
    final list = await loadBankProfiles();
    list.removeWhere((p) => p.id == id);
    await _secureStorage.write(
      key: _bankProfilesKey,
      value: jsonEncode(list.map((p) => p.toJson()).toList()),
    );
  }

  // --- Sổ lì xì mini (100% offline) ---
  Future<List<LixiLedgerEntry>> loadLedger() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ledgerKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => LixiLedgerEntry.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAtIso.compareTo(a.createdAtIso));
    } catch (_) {
      return [];
    }
  }

  Future<void> addLedgerEntry(LixiLedgerEntry entry) async {
    final list = await loadLedger();
    list.insert(0, entry);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _ledgerKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> deleteLedgerEntry(String id) async {
    final list = await loadLedger();
    list.removeWhere((e) => e.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _ledgerKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearLedger() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_ledgerKey);
  }

  // --- Câu chúc yêu thích offline ---
  Future<List<String>> loadFavoriteWishes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_favoriteWishesKey) ?? [];
  }

  Future<List<String>> toggleFavoriteWish(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return loadFavoriteWishes();
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_favoriteWishesKey) ?? []).toList();
    if (current.contains(trimmed)) {
      current.remove(trimmed);
    } else {
      current.insert(0, trimmed);
    }
    await prefs.setStringList(_favoriteWishesKey, current);
    return current;
  }

  // --- Vùng miền Tết (south = Hoa mai, north = Hoa đào) ---
  Future<String> loadRegion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_regionKey) ?? 'south';
  }

  Future<void> saveRegion(String region) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_regionKey, region);
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

final savedProjectsProvider = FutureProvider<List<CardProject>>((ref) {
  return ref.watch(storageServiceProvider).loadProjects();
});

final bankProfilesProvider = FutureProvider<List<BankAccountProfile>>((ref) {
  return ref.watch(storageServiceProvider).loadBankProfiles();
});

final ledgerEntriesProvider = FutureProvider<List<LixiLedgerEntry>>((ref) {
  return ref.watch(storageServiceProvider).loadLedger();
});

final favoriteWishesProvider = FutureProvider<List<String>>((ref) {
  return ref.watch(storageServiceProvider).loadFavoriteWishes();
});

final tetRegionProvider = FutureProvider<String>((ref) {
  return ref.watch(storageServiceProvider).loadRegion();
});

final lastQrConfigProvider = FutureProvider<QrConfig?>((ref) {
  return ref.watch(storageServiceProvider).loadLastQrConfig();
});
