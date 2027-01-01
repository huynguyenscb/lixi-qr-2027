import 'package:flutter_test/flutter_test.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/core/utils/crc16.dart';
import 'package:lixi_qr_2027/features/qr_setup/domain/vietqr_builder.dart';

void main() {
  group('VietQrBuilder', () {
    test('builds static QR when amount is 0', () {
      const cfg = QrConfig(
        bankCode: 'MB',
        bankShortName: 'MBBank',
        bankBin: '970422',
        accountNumber: '0123456789',
        accountName: 'NGUYEN VAN A',
        amount: 0,
        greetingMemo: 'Chúc mừng năm mới 2027!',
      );
      final payload = VietQrBuilder.buildPayload(cfg);

      expect(payload.startsWith('000201010211'), isTrue);
      expect(payload.contains('A000000727'), isTrue);
      expect(payload.contains('970422'), isTrue);
      expect(payload.contains('QRIBFTTA'), isTrue);
      expect(payload.contains('5303704'), isTrue);
      expect(payload.contains('5802VN'), isTrue);
      expect(payload.contains('CHUC MUNG NAM MOI 2027'), isTrue);
      // Static QR không có tag 54
      expect(payload.contains('53037045802VN'), isTrue);

      final body = payload.substring(0, payload.length - 4);
      final crc = payload.substring(payload.length - 4);
      expect(crc, calculateCrc16Ccitt(body));
    });

    test('builds dynamic QR with lucky amount 68000', () {
      const cfg = QrConfig(
        bankCode: 'VCB',
        bankShortName: 'Vietcombank',
        bankBin: '970436',
        accountNumber: '0987654321',
        accountName: 'TRAN THI B',
        amount: 68000,
        greetingMemo: 'Lì xì đầu xuân Đinh Mùi 2027',
      );
      final payload = VietQrBuilder.buildPayload(cfg);

      expect(payload.startsWith('000201010212'), isTrue);
      expect(payload.contains('53037045405680005802VN'), isTrue);
      expect(payload.contains('LI XI DAU XUAN DINH MUI 2027'), isTrue);

      final body = payload.substring(0, payload.length - 4);
      final crc = payload.substring(payload.length - 4);
      expect(crc, calculateCrc16Ccitt(body));
    });

    test('throws on invalid BIN or empty account', () {
      expect(
        () => VietQrBuilder.buildPayload(
          const QrConfig(
            bankCode: 'VCB',
            bankShortName: 'VCB',
            bankBin: '123',
            accountNumber: '0123456',
            accountName: 'A',
          ),
        ),
        throwsArgumentError,
      );
    });
  });
}
