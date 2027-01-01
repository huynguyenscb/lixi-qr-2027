import 'package:flutter_test/flutter_test.dart';
import 'package:lixi_qr_2027/core/utils/vietnam_text_normalizer.dart';

void main() {
  test('removes Vietnamese diacritics including d stroke', () {
    expect(
      VietnamTextNormalizer.removeDiacritics('Đinh Mùi 2027 — Vạn sự như ý, phát tài!'),
      'Dinh Mui 2027 — Van su nhu y, phat tai!',
    );
  });

  test('normalizes QR memo safely within length limit', () {
    final memo = VietnamTextNormalizer.toQrMemo(
      '🎉 Chúc mừng năm mới Đinh Mùi 2027 an khang thịnh vượng phát tài phát lộc!!!',
      maxLength: 50,
    );
    expect(memo.length <= 50, isTrue);
    expect(RegExp(r'^[A-Z0-9 ,.\-]+$').hasMatch(memo), isTrue);
    expect(memo.startsWith('CHUC MUNG NAM MOI DINH MUI 2027'), isTrue);
  });
}
