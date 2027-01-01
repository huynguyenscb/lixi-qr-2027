/// Tiện ích chuẩn hóa tiếng Việt sang ASCII an toàn cho nội dung chuyển khoản VietQR.
class VietnamTextNormalizer {
  VietnamTextNormalizer._();

  static const String _diacriticsMapSource =
      'àáạảãâầấậẩẫăằắặẳẵ'
      'èéẹẻẽêềếệểễ'
      'ìíịỉĩ'
      'òóọỏõôồốộổỗơờớợởỡ'
      'ùúụủũưừứựửữ'
      'ỳýỵỷỹ'
      'đ'
      'ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴ'
      'ÈÉẸẺẼÊỀẾỆỂỄ'
      'ÌÍỊỈĨ'
      'ÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠ'
      'ÙÚỤỦŨƯỪỨỰỬỮ'
      'ỲÝỴỶỸ'
      'Đ';

  static const String _diacriticsMapTarget =
      'aaaaaaaaaaaaaaaaa'
      'eeeeeeeeeee'
      'iiiii'
      'ooooooooooooooooo'
      'uuuuuuuuuuu'
      'yyyyy'
      'd'
      'AAAAAAAAAAAAAAAAA'
      'EEEEEEEEEEE'
      'IIIII'
      'OOOOOOOOOOOOOOOOO'
      'UUUUUUUUUUU'
      'YYYYY'
      'D';

  static String removeDiacritics(String input) {
    final buffer = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final ch = input[i];
      final idx = _diacriticsMapSource.indexOf(ch);
      buffer.write(idx >= 0 ? _diacriticsMapTarget[idx] : ch);
    }
    return buffer.toString();
  }

  /// Chuẩn hóa nội dung chuyển khoản VietQR:
  /// - Bỏ dấu tiếng Việt (kể cả đ/Đ)
  /// - Loại bỏ ký tự đặc biệt/emoji dễ gây lỗi trên một số app ngân hàng
  /// - Rút gọn khoảng trắng thừa
  /// - Cắt an toàn theo [maxLength] (ưu tiên không cắt giữa từ nếu có thể)
  static String toQrMemo(String raw, {int maxLength = 50}) {
    final cleaned = removeDiacritics(raw)
        .replaceAll(RegExp(r'[^A-Za-z0-9 ,.\-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toUpperCase();

    if (cleaned.length <= maxLength) return cleaned;
    final truncated = cleaned.substring(0, maxLength);
    final lastSpace = truncated.lastIndexOf(' ');
    if (lastSpace >= maxLength - 12 && lastSpace > 0) {
      return truncated.substring(0, lastSpace).trim();
    }
    return truncated.trim();
  }

  /// Chuẩn hóa tên chủ tài khoản hiển thị trên thiệp / QR (viết hoa, bỏ dấu).
  static String toAccountHolderName(String raw) {
    return removeDiacritics(raw)
        .replaceAll(RegExp(r'[^A-Za-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toUpperCase();
  }
}
