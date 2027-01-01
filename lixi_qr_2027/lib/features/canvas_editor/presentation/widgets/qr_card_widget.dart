import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/core/utils/vietnam_text_normalizer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/canvas_layer.dart';
import 'package:lixi_qr_2027/features/qr_setup/domain/vietqr_builder.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrCardWidget extends StatelessWidget {
  const QrCardWidget({
    super.key,
    required this.qrConfig,
    required this.style,
    this.showAccountNumber = true,
    this.showAccountName = true,
    this.isUnsafeSize = false,
  });

  final QrConfig qrConfig;
  final QrCardStyle style;
  final bool showAccountNumber;
  final bool showAccountName;
  final bool isUnsafeSize;

  @override
  Widget build(BuildContext context) {
    String? payload;
    try {
      payload = VietQrBuilder.buildPayload(qrConfig);
    } catch (_) {
      payload = null;
    }

    final (bg, border, titleColor, subColor) = switch (style) {
      QrCardStyle.redGold => (
          const Color(0xFFFFFFFF),
          const Color(0xFFF8C846),
          const Color(0xFF9A1B23),
          const Color(0xFF4E342E),
        ),
      QrCardStyle.minimalWhite => (
          const Color(0xFFFFFFFF),
          const Color(0xFFE0E0E0),
          const Color(0xFF212121),
          const Color(0xFF616161),
        ),
      QrCardStyle.goldRoyal => (
          const Color(0xFFFFFBF0),
          const Color(0xFFD49B1A),
          const Color(0xFF7B4A00),
          const Color(0xFF5D4037),
        ),
    };

    final displayName = VietnamTextNormalizer.toAccountHolderName(qrConfig.accountName);
    final amountText = qrConfig.amount > 0
        ? '${NumberFormat('#,###', 'vi_VN').format(qrConfig.amount)}đ'
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isUnsafeSize ? Colors.deepOrange : border,
          width: isUnsafeSize ? 3.0 : 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'QUÉT LÌ XÌ • ${qrConfig.bankShortName.toUpperCase()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: titleColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          // Quiet zone trắng an toàn tuyệt đối cho mọi app ngân hàng quét nhạy
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: AspectRatio(
              aspectRatio: 1,
              child: payload == null
                  ? const Center(
                      child: Icon(Icons.qr_code_2, size: 72, color: Colors.black38),
                    )
                  : QrImageView(
                      data: payload,
                      version: QrVersions.auto,
                      backgroundColor: Colors.white,
                      errorCorrectionLevel: QrErrorCorrectLevel.M,
                      gapless: false,
                    ),
            ),
          ),
          const SizedBox(height: 6),
          if (showAccountName && displayName.isNotEmpty)
            Text(
              displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: titleColor,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          if (showAccountNumber)
            Text(
              qrConfig.accountNumber,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: subColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          if (amountText != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: titleColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Gợi ý: $amountText',
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 3),
          Text(
            'VIETQR • NAPAS 247',
            style: TextStyle(
              color: subColor.withValues(alpha: 0.7),
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
