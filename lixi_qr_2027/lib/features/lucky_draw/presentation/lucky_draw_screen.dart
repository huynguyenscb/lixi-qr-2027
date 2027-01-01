import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/models/bank_account_profile.dart';
import 'package:lixi_qr_2027/core/models/fortune_item.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:lixi_qr_2027/core/utils/vietnam_text_normalizer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/lucky_draw/data/fortune_repository.dart';
import 'package:lixi_qr_2027/features/qr_setup/domain/vietqr_builder.dart';
import 'package:qr_flutter/qr_flutter.dart';

class LuckyDrawScreen extends ConsumerStatefulWidget {
  const LuckyDrawScreen({super.key});

  @override
  ConsumerState<LuckyDrawScreen> createState() => _LuckyDrawScreenState();
}

class _LuckyDrawScreenState extends ConsumerState<LuckyDrawScreen>
    with SingleTickerProviderStateMixin {
  final _random = Random();
  final _currency = NumberFormat('#,###', 'vi_VN');

  static const List<int> _presetLuckyPool = [
    20000,
    39000,
    50000,
    68000,
    79000,
    88000,
    99000,
    168000,
    200000,
  ];

  late final AnimationController _spinController;
  String _selectedTopic = 'all';
  bool _useFortuneAmount = true;
  int _minAmount = 20000;
  int _maxAmount = 168000;
  bool _spinning = false;
  FortuneItem? _currentFortune;
  int _currentAmount = 0;
  BankAccountProfile? _selectedProfile;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  Future<void> _draw() async {
    if (_spinning) return;
    HapticFeedback.mediumImpact();
    setState(() => _spinning = true);
    _spinController.forward(from: 0);

    final fortune = await ref
        .read(fortuneRepositoryProvider)
        .drawRandom(topic: _selectedTopic);

    await Future<void>.delayed(const Duration(milliseconds: 450));

    int amount;
    if (_useFortuneAmount) {
      amount = fortune.luckyAmount;
    } else {
      final filtered = _presetLuckyPool
          .where((v) => v >= _minAmount && v <= _maxAmount)
          .toList();
      if (filtered.isNotEmpty) {
        amount = filtered[_random.nextInt(filtered.length)];
      } else {
        final steps = ((_maxAmount - _minAmount) / 1000).floor().clamp(0, 500);
        amount = _minAmount + (_random.nextInt(steps + 1) * 1000);
      }
    }

    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() {
      _currentFortune = fortune;
      _currentAmount = amount;
      _spinning = false;
    });
  }

  QrConfig? _activeQrConfig(
    List<BankAccountProfile> profiles,
    QrConfig? fallbackLast,
  ) {
    final fortune = _currentFortune;
    final memo = fortune == null
        ? 'Lì xì đầu xuân Đinh Mùi 2027'
        : 'Loc ${fortune.title} 2027';

    BankAccountProfile? chosen = _selectedProfile;
    if (chosen == null && profiles.isNotEmpty) {
      chosen = profiles.firstWhere(
        (p) => p.isDefault,
        orElse: () => profiles.first,
      );
    }

    if (chosen != null) {
      return chosen.toQrConfig(
        amount: _currentAmount,
        greetingMemo: memo,
      );
    }
    if (fallbackLast != null && fallbackLast.accountNumber.trim().isNotEmpty) {
      return fallbackLast.copyWith(
        amount: _currentAmount,
        greetingMemo: memo,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final profilesAsync = ref.watch(bankProfilesProvider);
    final lastQrAsync = ref.watch(lastQrConfigProvider);
    final profiles = profilesAsync.valueOrNull ?? const [];
    final lastQr = lastQrAsync.valueOrNull;
    final qrConfig = _activeQrConfig(profiles, lastQr);

    String? payload;
    if (qrConfig != null && qrConfig.accountNumber.trim().isNotEmpty) {
      try {
        payload = VietQrBuilder.buildPayload(qrConfig);
      } catch (_) {
        payload = null;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quay Lì Xì & Gieo Quẻ'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Chọn chủ đề quẻ
          const Text(
            'Chủ đề quẻ Đinh Mùi 2027',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.fortuneTopics.map((topic) {
              return ChoiceChip(
                label: Text(topic.label),
                selected: _selectedTopic == topic.id,
                onSelected: (_) => setState(() => _selectedTopic = topic.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Chế độ chọn số tiền
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Lấy số tiền may mắn theo quẻ',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Tắt nếu muốn quay ngẫu nhiên trong dải tự chọn',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _useFortuneAmount,
                    onChanged: (v) => setState(() => _useFortuneAmount = v),
                  ),
                  if (!_useFortuneAmount) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Dải quay: ${_currency.format(_minAmount)}đ – ${_currency.format(_maxAmount)}đ',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    RangeSlider(
                      min: 10000,
                      max: 500000,
                      divisions: 49,
                      values: RangeValues(
                        _minAmount.toDouble(),
                        _maxAmount.toDouble(),
                      ),
                      labels: RangeLabels(
                        '${(_minAmount / 1000).round()}k',
                        '${(_maxAmount / 1000).round()}k',
                      ),
                      onChanged: (range) {
                        setState(() {
                          _minAmount = (range.start / 1000).round() * 1000;
                          _maxAmount = (range.end / 1000).round() * 1000;
                        });
                      },
                    ),
                  ],
                  if (profiles.isNotEmpty) ...[
                    const Divider(height: 20),
                    const Text(
                      'Tài khoản nhận lì xì',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: profiles.map((p) {
                        final isSelected = (_selectedProfile?.id ??
                                profiles
                                    .firstWhere(
                                      (e) => e.isDefault,
                                      orElse: () => profiles.first,
                                    )
                                    .id) ==
                            p.id;
                        return ChoiceChip(
                          label: Text('${p.label} • ${p.bankShortName}'),
                          selected: isSelected,
                          onSelected: (_) =>
                              setState(() => _selectedProfile = p),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Nút quay lớn
          FilledButton.icon(
            onPressed: _spinning ? null : _draw,
            icon: RotationTransition(
              turns: _spinController,
              child: const Icon(Icons.casino_outlined),
            ),
            label: Text(
              _currentFortune == null
                  ? 'Quay lì xì & gieo quẻ đầu năm'
                  : 'Quay lại quẻ khác',
            ),
          ),
          const SizedBox(height: 18),

          // Kết quả quẻ
          if (_currentFortune != null) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Container(
                key: ValueKey('${_currentFortune!.id}-$_currentAmount'),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8E0E17), Color(0xFFC62828)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFFF8C846),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8C846).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFF8C846)),
                      ),
                      child: Text(
                        _currentFortune!.rank.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFFFFE082),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _currentFortune!.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentFortune!.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Con số lộc gợi ý',
                      style: TextStyle(
                        color: const Color(0xFFFFE082).withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${_currency.format(_currentAmount)} đ',
                      style: const TextStyle(
                        color: Color(0xFFF8C846),
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // QR động tương ứng
            if (payload != null && qrConfig != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        'Mã VietQR động đã sẵn sàng',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${qrConfig.bankShortName} • ${qrConfig.accountNumber}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE5D2B8)),
                        ),
                        child: QrImageView(
                          data: payload,
                          version: QrVersions.auto,
                          size: 196,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Nội dung CK: ${VietnamTextNormalizer.toQrMemo(qrConfig.greetingMemo, maxLength: AppConstants.maxQrMemoLength)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(
                                    text:
                                        '${_currentFortune!.title} (${_currentFortune!.rank}): ${_currentFortune!.message} — Lộc gợi ý: ${_currency.format(_currentAmount)}đ',
                                  ),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Đã copy quẻ đầu năm!'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy_all_outlined, size: 18),
                              label: const Text('Copy quẻ'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                ref
                                    .read(canvasEditorProvider.notifier)
                                    .updateQrConfig(qrConfig);
                                context.push('/editor');
                              },
                              icon: const Icon(Icons.palette_outlined, size: 18),
                              label: const Text('Tạo thiệp'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        'Chưa có tài khoản ngân hàng để sinh VietQR động',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/qr-setup'),
                        icon: const Icon(Icons.account_balance_outlined),
                        label: const Text('Cấu hình tài khoản ngay'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
