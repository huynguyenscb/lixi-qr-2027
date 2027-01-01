import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/core/models/wish_item.dart';

class WishDataset {
  const WishDataset({
    required this.qrGreetings,
    required this.cardGreetings,
    required this.thankYouReplies,
  });

  final List<WishItem> qrGreetings;
  final List<WishItem> cardGreetings;
  final List<WishItem> thankYouReplies;
}

class WishRepository {
  WishDataset? _cache;
  final _random = Random();

  Future<WishDataset> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/wishes_2027.json');
    final map = jsonDecode(raw) as Map<String, dynamic>;

    List<WishItem> parseList(String key) {
      final list = (map[key] as List<dynamic>?) ?? const [];
      return list
          .map((e) => WishItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    }

    _cache = WishDataset(
      qrGreetings: parseList('qr_greetings'),
      cardGreetings: parseList('card_greetings'),
      thankYouReplies: parseList('thank_you_replies'),
    );
    return _cache!;
  }

  Future<List<WishItem>> getThankYouReplies({
    required String role,
    required String style,
  }) async {
    final data = await load();
    final exact = data.thankYouReplies
        .where((w) => w.role == role && w.style == style)
        .toList();
    if (exact.isNotEmpty) return exact;

    final byRole = data.thankYouReplies.where((w) => w.role == role).toList();
    if (byRole.isNotEmpty) return byRole;

    return data.thankYouReplies;
  }

  Future<WishItem> pickRandomQrGreeting() async {
    final data = await load();
    return data.qrGreetings[_random.nextInt(data.qrGreetings.length)];
  }
}

final wishRepositoryProvider = Provider<WishRepository>((ref) {
  return WishRepository();
});

final wishDatasetProvider = FutureProvider<WishDataset>((ref) {
  return ref.watch(wishRepositoryProvider).load();
});
