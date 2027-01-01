import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';

class AiWishService {
  AiWishService()
      : _dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 8),
            sendTimeout: const Duration(seconds: 4),
          ),
        );

  final Dio _dio;

  bool get isConfigured => AppConstants.aiProxyUrl.trim().isNotEmpty;

  /// Gọi proxy Cloudflare Worker để sinh câu chúc cá nhân hóa bằng AI.
  /// Không gửi bất kỳ thông tin ngân hàng hay ảnh cá nhân nào.
  Future<String?> generateWish({
    required String kind,
    required String role,
    required String style,
    String recipientName = '',
    String note = '',
  }) async {
    if (!isConfigured) return null;
    try {
      final base = AppConstants.aiProxyUrl.trim().replaceAll(RegExp(r'/+$'), '');
      final res = await _dio.post<Map<String, dynamic>>(
        '$base/api/wish',
        data: {
          'kind': kind,
          'role': role,
          'style': style,
          'recipientName': recipientName.trim(),
          'note': note.trim(),
        },
      );
      final text = res.data?['text'] as String?;
      if (text == null || text.trim().isEmpty) return null;
      return text.trim();
    } catch (_) {
      return null;
    }
  }
}

final aiWishServiceProvider = Provider<AiWishService>((ref) {
  return AiWishService();
});
