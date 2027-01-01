import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Theo dõi trạng thái mạng để tự động chuyển giữa chế độ gợi ý câu chúc Online/Offline.
final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();

  bool hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  final initial = await connectivity.checkConnectivity();
  yield hasConnection(initial);

  await for (final results in connectivity.onConnectivityChanged) {
    yield hasConnection(results);
  }
});
