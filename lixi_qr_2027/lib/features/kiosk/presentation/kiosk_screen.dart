import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/models/bank_account_profile.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:lixi_qr_2027/features/qr_setup/domain/vietqr_builder.dart';
import 'package:qr_flutter/qr_flutter.dart';

class KioskScreen extends ConsumerStatefulWidget {
  const KioskScreen({super.key});

  @override
  ConsumerState<KioskScreen> createState() => _KioskScreenState();
}

class _KioskScreenState extends ConsumerState<KioskScreen> {
  final _currency = NumberFormat('#,###', 'vi_VN');
  Timer? _timer;
  Duration _remaining = Duration.zero;
  int _selectedAmount = 0;
  bool _hideAccountNumber = false;
  BankAccountProfile? _selectedProfile;
  int _greetingIndex = 0;

  static const List<String> _greetings = [
    'Chúc Mừng Năm Mới Đinh Mùi 2027 — An Khang Thịnh Vượng!',
    'Quét mã lấy lộc đầu xuân — Vạn Sự Như Ý, Tấn Tài Tấn Lộc!',
    'Lì xì may mắn, cả năm rủng rỉnh và ngập tràn tiếng cười!',
    'Cung chúc tân xuân — Gia đình bình an, công việc hanh thông!',
  ];

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateCountdown();
    });
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _timer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _updateCountdown() {
    final now = DateTime.now();
    final diff = AppConstants.tet2027Date.difference(now);
    if (!mounted) return;
    setState(() {
      _remaining = diff.isNegative ? Duration.zero : diff;
    });
  }

  String _mask(String stk) {
    final trimmed = stk.trim();
    if (trimmed.length <= 4) return trimmed;
    return '•••• ${trimmed.substring(trimmed.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(bankProfilesProvider).valueOrNull ?? const [];
    final lastQr = ref.watch(lastQrConfigProvider).valueOrNull;

    BankAccountProfile? chosen = _selectedProfile;
    if (chosen == null && profiles.isNotEmpty) {
      chosen = profiles.firstWhere(
        (p) => p.isDefault,
        orElse: () => profiles.first,
      );
    }

    final greeting = _greetings[_greetingIndex % _greetings.length];
    final QrConfig? qrConfig = chosen != null
        ? chosen.toQrConfig(amount: _selectedAmount, greetingMemo: greeting)
        : (lastQr != null && lastQr.accountNumber.trim().isNotEmpty
            ? lastQr.copyWith(amount: _selectedAmount, greetingMemo: greeting)
            : null);

    String? payload;
    if (qrConfig != null) {
      try {
        payload = VietQrBuilder.buildPayload(qrConfig);
      } catch (_) {
        payload = null;
      }
    }

    final days = _remaining.inDays;
    final hours = _remaining.inHours % 24;
    final mins = _remaining.inMinutes % 60;
    final secs = _remaining.inSeconds % 60;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF5D0A10), Color(0xFFA81920), Color(0xFF7B0E14)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              children: [
                // Top bar kín đáo
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Thoát chế độ bàn trà',
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => context.pop(),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8C846).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFF8C846)),
                      ),
                      child: const Text(
                        'TRẠM LÌ XÌ ĐINH MÙI 2027',
                        style: TextStyle(
                          color: Color(0xFFFFE082),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: _hideAccountNumber ? 'Hiện STK' : 'Ẩn bớt STK',
                      icon: Icon(
                        _hideAccountNumber
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white70,
                      ),
                      onPressed: () => setState(
                        () => _hideAccountNumber = !_hideAccountNumber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Đếm ngược Tết 2027
                if (_remaining > Duration.zero)
                  Text(
                    'Đếm ngược Mùng 1 Tết: $days ngày ${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: Color(0xFFFFE082),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  const Text(
                    'CHÚC MỪNG NĂM MỚI XUÂN ĐINH MÙI 2027!',
                    style: TextStyle(
                      color: Color(0xFFFFE082),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                const Spacer(),

                // Lời chúc vuốt / chạm đổi câu
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _greetingIndex++);
                  },
                  child: Column(
                    children: [
                      Text(
                        greeting,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '(Chạm vào lời chúc để đổi câu)',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Khung QR lớn đặt trên bàn trà
                if (payload != null && qrConfig != null)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: const Color(0xFFF8C846),
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        QrImageView(
                          data: payload,
                          version: QrVersions.auto,
                          size: 240,
                          backgroundColor: Colors.white,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          qrConfig.accountName.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFF7F0000),
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${qrConfig.bankShortName} • ${_hideAccountNumber ? _mask(qrConfig.accountNumber) : qrConfig.accountNumber}',
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (_selectedAmount > 0) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0D4),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Số tiền lộc: ${_currency.format(_selectedAmount)}đ',
                              style: const TextStyle(
                                color: Color(0xFF8E0E17),
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white30),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Chưa có tài khoản VietQR',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: () => context.push('/qr-setup'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFF8C846),
                            foregroundColor: const Color(0xFF6B0E14),
                          ),
                          child: const Text('Thiết lập tài khoản'),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),

                // Chọn nhanh mức tiền lộc
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: AppConstants.luckyAmounts.map((item) {
                      final selected = _selectedAmount == item.amount;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(item.amount == 0 ? 'Tự nhập' : item.label),
                          selected: selected,
                          selectedColor: const Color(0xFFF8C846),
                          labelStyle: TextStyle(
                            color: selected
                                ? const Color(0xFF6B0E14)
                                : Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          side: BorderSide(
                            color: selected
                                ? const Color(0xFFF8C846)
                                : Colors.white38,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedAmount = item.amount);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),

                if (profiles.length > 1) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: profiles.map((p) {
                        final selected = chosen?.id == p.id;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ActionChip(
                            label: Text('${p.label} (${p.bankShortName})'),
                            backgroundColor: selected
                                ? const Color(0xFFFFE082)
                                : Colors.white.withValues(alpha: 0.14),
                            labelStyle: TextStyle(
                              color: selected
                                  ? const Color(0xFF6B0E14)
                                  : Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedProfile = p);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
