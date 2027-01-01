import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/core/utils/crc16.dart';
import 'package:lixi_qr_2027/core/utils/vietnam_text_normalizer.dart';

/// Builder tạo chuỗi payload **VietQR chuẩn EMVCo / NAPAS 247** hoàn toàn offline.
class VietQrBuilder {
  VietQrBuilder._();

  static const String _napasGuid = 'A000000727';
  static const String _serviceToAccount = 'QRIBFTTA';
  static const String _currencyVnd = '704';
  static const String _countryVn = 'VN';

  static String _tlv(String id, String value) {
    final len = value.length.toString().padLeft(2, '0');
    return '$id$len$value';
  }

  /// Trả về chuỗi payload VietQR đầy đủ có CRC16.
  static String buildPayload(
    QrConfig config, {
    int maxMemoLength = 50,
  }) {
    final bin = config.bankBin.trim();
    final account = config.accountNumber.replaceAll(RegExp(r'\s+'), '').trim();

    if (!RegExp(r'^\d{6}$').hasMatch(bin)) {
      throw ArgumentError('Mã BIN ngân hàng không hợp lệ (cần đúng 6 chữ số).');
    }
    if (account.isEmpty || account.length > 25) {
      throw ArgumentError('Số tài khoản không hợp lệ.');
    }

    final isDynamic = config.amount > 0;
    final beneficiary = _tlv('00', bin) + _tlv('01', account);
    final merchantAccountInfo =
        _tlv('00', _napasGuid) +
        _tlv('01', beneficiary) +
        _tlv('02', _serviceToAccount);

    final buffer = StringBuffer()
      ..write(_tlv('00', '01'))
      ..write(_tlv('01', isDynamic ? '12' : '11'))
      ..write(_tlv('38', merchantAccountInfo))
      ..write(_tlv('53', _currencyVnd));

    if (isDynamic) {
      buffer.write(_tlv('54', config.amount.toString()));
    }

    buffer.write(_tlv('58', _countryVn));

    final memo = VietnamTextNormalizer.toQrMemo(
      config.greetingMemo,
      maxLength: maxMemoLength,
    );
    if (memo.isNotEmpty) {
      final additionalData = _tlv('08', memo);
      buffer.write(_tlv('62', additionalData));
    }

    buffer.write('6304');
    final payloadWithoutCrc = buffer.toString();
    final crc = calculateCrc16Ccitt(payloadWithoutCrc);
    return '$payloadWithoutCrc$crc';
  }
}
