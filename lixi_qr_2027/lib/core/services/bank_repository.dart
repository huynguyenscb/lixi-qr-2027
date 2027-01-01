import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/core/models/bank_info.dart';

class BankRepository {
  List<BankInfo>? _cache;

  Future<List<BankInfo>> getBanks() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/banks.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _cache = list
        .map((e) => BankInfo.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _cache!;
  }
}

final bankRepositoryProvider = Provider<BankRepository>((ref) {
  return BankRepository();
});

final banksProvider = FutureProvider<List<BankInfo>>((ref) {
  return ref.watch(bankRepositoryProvider).getBanks();
});
