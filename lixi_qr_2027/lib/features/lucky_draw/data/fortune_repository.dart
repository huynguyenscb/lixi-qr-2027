import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/core/models/fortune_item.dart';

class FortuneRepository {
  List<FortuneItem>? _cache;
  final _random = Random();

  Future<List<FortuneItem>> loadAll() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/fortunes_2027.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _cache = list
        .map((e) => FortuneItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _cache!;
  }

  Future<FortuneItem> drawRandom({String topic = 'all'}) async {
    final all = await loadAll();
    final pool = topic == 'all'
        ? all
        : all.where((f) => f.topic == topic).toList(growable: false);
    final source = pool.isNotEmpty ? pool : all;
    return source[_random.nextInt(source.length)];
  }
}

final fortuneRepositoryProvider = Provider<FortuneRepository>((ref) {
  return FortuneRepository();
});
