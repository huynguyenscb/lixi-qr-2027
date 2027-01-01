import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/models/bank_account_profile.dart';
import 'package:lixi_qr_2027/core/models/bank_info.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/core/services/bank_repository.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:lixi_qr_2027/core/utils/vietnam_text_normalizer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/qr_setup/domain/vietqr_builder.dart';
import 'package:lixi_qr_2027/features/wishes/data/wish_repository.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';

class QrSetupScreen extends ConsumerStatefulWidget {
  const QrSetupScreen({super.key, this.fromEditor = false});

  final bool fromEditor;

  @override
  ConsumerState<QrSetupScreen> createState() => _QrSetupScreenState();
}

class _QrSetupScreenState extends ConsumerState<QrSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _accountCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _customAmountCtrl = TextEditingController();
  final _memoCtrl = TextEditingController(
    text: 'Chúc mừng năm mới 2027 an khang thịnh vượng',
  );

  BankInfo? _selectedBank;
  int _selectedAmount = 0;
  bool _isCustomAmount = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
  }

  Future<void> _prefill() async {
    final banks = await ref.read(banksProvider.future);
    QrConfig? initial;
    if (widget.fromEditor) {
      initial = ref.read(canvasEditorProvider).qrConfig;
    } else {
      initial = await ref.read(storageServiceProvider).loadLastQrConfig();
    }

    if (!mounted) return;
    setState(() {
      if (initial != null) {
        _selectedBank = banks.firstWhere(
          (b) => b.bin == initial!.bankBin,
          orElse: () => banks.first,
        );
        _accountCtrl.text = initial.accountNumber;
        _nameCtrl.text = initial.accountName;
        _memoCtrl.text = initial.greetingMemo;
        _selectedAmount = initial.amount;
        final isPreset = AppConstants.luckyAmounts.any((p) => p.amount == initial!.amount);
        if (!isPreset && initial.amount > 0) {
          _isCustomAmount = true;
          _customAmountCtrl.text = initial.amount.toString();
        }
      } else {
        _selectedBank = banks.first;
      }
    });
  }

  @override
  void dispose() {
    _accountCtrl.dispose();
    _nameCtrl.dispose();
    _customAmountCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  QrConfig? _buildCurrentConfig() {
    final bank = _selectedBank;
    if (bank == null) return null;
    final amount = _isCustomAmount
        ? (int.tryParse(_customAmountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        : _selectedAmount;
    return QrConfig(
      bankCode: bank.code,
      bankShortName: bank.shortName,
      bankBin: bank.bin,
      accountNumber: _accountCtrl.text.replaceAll(RegExp(r'\s+'), '').trim(),
      accountName: _nameCtrl.text.trim(),
      amount: amount,
      greetingMemo: _memoCtrl.text.trim(),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cfg = _buildCurrentConfig();
    if (cfg == null) return;

    final storage = ref.read(storageServiceProvider);
    await storage.saveLastQrConfig(cfg);
    final existing = await storage.loadBankProfiles();
    final alreadyExists = existing.any(
      (p) =>
          p.bankBin == cfg.bankBin &&
          p.accountNumber == cfg.accountNumber,
    );
    if (!alreadyExists) {
      await storage.saveBankProfile(
        BankAccountProfile(
          id: const Uuid().v4(),
          label: cfg.bankShortName,
          bankCode: cfg.bankCode,
          bankShortName: cfg.bankShortName,
          bankBin: cfg.bankBin,
          accountNumber: cfg.accountNumber,
          accountName: cfg.accountName,
          isDefault: existing.isEmpty,
        ),
      );
      ref.invalidate(bankProfilesProvider);
    }
    final editor = ref.read(canvasEditorProvider.notifier);

    if (widget.fromEditor) {
      editor.updateQrConfig(cfg);
      if (mounted) context.pop();
    } else {
      editor.startNewWithQr(cfg);
      if (mounted) context.push('/editor');
    }
  }

  Future<void> _saveCurrentAsProfile(List<BankInfo> banks) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cfg = _buildCurrentConfig();
    if (cfg == null) return;

    final labelCtrl = TextEditingController(text: cfg.bankShortName);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lưu tài khoản nhanh'),
        content: TextField(
          controller: labelCtrl,
          decoration: const InputDecoration(
            labelText: 'Tên gợi nhớ',
            hintText: 'VD: Cá nhân, Gia đình, MoMo...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    final label = labelCtrl.text.trim();
    labelCtrl.dispose();
    if (confirmed != true) return;

    final bank = banks.firstWhere(
      (b) => b.bin == cfg.bankBin,
      orElse: () => banks.first,
    );
    await ref.read(storageServiceProvider).saveBankProfile(
          BankAccountProfile(
            id: const Uuid().v4(),
            label: label.isEmpty ? bank.shortName : label,
            bankCode: cfg.bankCode,
            bankShortName: cfg.bankShortName,
            bankBin: cfg.bankBin,
            accountNumber: cfg.accountNumber,
            accountName: cfg.accountName,
            isDefault: true,
          ),
        );
    ref.invalidate(bankProfilesProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã lưu tài khoản "${label.isEmpty ? bank.shortName : label}"')),
    );
  }

  void _applyProfile(BankAccountProfile profile, List<BankInfo> banks) {
    setState(() {
      _selectedBank = banks.firstWhere(
        (b) => b.bin == profile.bankBin,
        orElse: () => banks.first,
      );
      _accountCtrl.text = profile.accountNumber;
      _nameCtrl.text = profile.accountName;
    });
  }

  Future<void> _pickRandomGreeting() async {
    final item = await ref.read(wishRepositoryProvider).pickRandomQrGreeting();
    setState(() => _memoCtrl.text = item.text);
  }

  void _openBankPicker(List<BankInfo> banks) {
    final searchCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (_, setModalState) {
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = banks.where((b) {
            if (q.isEmpty) return true;
            return b.shortName.toLowerCase().contains(q) ||
                b.name.toLowerCase().contains(q) ||
                b.code.toLowerCase().contains(q) ||
                b.bin.contains(q);
          }).toList();

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: searchCtrl,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Tìm ngân hàng (VD: VCB, MB, Techcombank...)',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final bank = filtered[i];
                      final isSelected = _selectedBank?.bin == bank.bin;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFFFF0D4),
                          child: Text(
                            bank.code.substring(0, bank.code.length >= 3 ? 3 : bank.code.length),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF9A1B23),
                            ),
                          ),
                        ),
                        title: Text(bank.shortName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${bank.name} • BIN ${bank.bin}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: Color(0xFFB71C1C))
                            : null,
                        onTap: () {
                          setState(() => _selectedBank = bank);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final banksAsync = ref.watch(banksProvider);
    final profiles = ref.watch(bankProfilesProvider).valueOrNull ?? const [];
    final config = _buildCurrentConfig();
    final memoPreview = VietnamTextNormalizer.toQrMemo(
      _memoCtrl.text,
      maxLength: AppConstants.maxQrMemoLength,
    );

    String? previewPayload;
    if (config != null && config.accountNumber.isNotEmpty) {
      try {
        previewPayload = VietQrBuilder.buildPayload(config);
      } catch (_) {
        previewPayload = null;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fromEditor ? 'Cập nhật mã VietQR' : 'Thông tin ngân hàng'),
      ),
      body: banksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Lỗi tải danh sách ngân hàng: $err')),
        data: (banks) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // Chuyển nhanh nhiều tài khoản ngân hàng đã lưu
              if (profiles.isNotEmpty) ...[
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tài khoản đã lưu',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _saveCurrentAsProfile(banks),
                      icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                      label: const Text('Lưu thêm'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: profiles.map((p) {
                    final selected = _selectedBank?.bin == p.bankBin &&
                        _accountCtrl.text.trim() == p.accountNumber;
                    return InputChip(
                      label: Text('${p.label} • ${p.maskedAccountNumber}'),
                      selected: selected,
                      onPressed: () => _applyProfile(p, banks),
                      onDeleted: () async {
                        await ref
                            .read(storageServiceProvider)
                            .deleteBankProfile(p.id);
                        ref.invalidate(bankProfilesProvider);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],

              // Card preview QR trực tiếp
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEBD7B7)),
                        ),
                        child: previewPayload == null
                            ? const Icon(Icons.qr_code_2, size: 54, color: Colors.black26)
                            : QrImageView(
                                data: previewPayload,
                                version: QrVersions.auto,
                                backgroundColor: Colors.white,
                                errorCorrectionLevel: QrErrorCorrectLevel.M,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Xem trước mã VietQR (Offline)',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ngân hàng: ${_selectedBank?.shortName ?? 'Chưa chọn'}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Số tiền: ${(config?.amount ?? 0) > 0 ? '${NumberFormat('#,###', 'vi_VN').format(config!.amount)}đ' : 'Khách tự nhập'}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Dữ liệu chỉ lưu cục bộ trên máy bạn.',
                              style: TextStyle(fontSize: 11, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Text('1. Chọn ngân hàng', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openBankPicker(banks),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    suffixIcon: Icon(Icons.arrow_drop_down),
                  ),
                  child: Text(
                    _selectedBank == null
                        ? 'Chạm để chọn ngân hàng'
                        : '${_selectedBank!.shortName} (${_selectedBank!.bin})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              const Text('2. Số tài khoản & Tên chủ tài khoản', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _accountCtrl,
                keyboardType: TextInputType.text,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Số tài khoản',
                  hintText: 'VD: 0123456789',
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                ),
                validator: (v) {
                  final cleaned = (v ?? '').replaceAll(RegExp(r'\s+'), '');
                  if (cleaned.isEmpty) return 'Vui lòng nhập số tài khoản';
                  if (cleaned.length > 25) return 'Số tài khoản không hợp lệ';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Tên chủ tài khoản (hiển thị trên thiệp)',
                  hintText: 'VD: NGUYEN VAN A',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),

              const Text('3. Gợi ý số tiền lì xì may mắn', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...AppConstants.luckyAmounts.map(
                    (preset) => ChoiceChip(
                      label: Text(preset.label),
                      selected: !_isCustomAmount && _selectedAmount == preset.amount,
                      onSelected: (_) => setState(() {
                        _isCustomAmount = false;
                        _selectedAmount = preset.amount;
                      }),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Số khác'),
                    selected: _isCustomAmount,
                    onSelected: (_) => setState(() => _isCustomAmount = true),
                  ),
                ],
              ),
              if (_isCustomAmount) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customAmountCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nhập số tiền gợi ý (VNĐ)',
                    hintText: 'VD: 100000',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
              ],
              const SizedBox(height: 16),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '4. Lời chúc Tết hiển thị khi quét trên app ngân hàng',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pickRandomGreeting,
                    icon: const Icon(Icons.casino_outlined, size: 18),
                    label: const Text('Gợi ý khác'),
                  ),
                ],
              ),
              TextFormField(
                controller: _memoCtrl,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'VD: Chúc mừng năm mới 2027 an khang thịnh vượng',
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF0D5A8)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nội dung thực tế trên app ngân hàng (${memoPreview.length}/${AppConstants.maxQrMemoLength} ký tự):',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF7B4A00)),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      memoPreview.isEmpty ? '(Để trống)' : memoPreview,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF8E0E17)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              FilledButton.icon(
                onPressed: _submit,
                icon: Icon(widget.fromEditor ? Icons.check : Icons.brush_outlined),
                label: Text(widget.fromEditor ? 'Cập nhật vào thiệp' : 'Tiếp tục thiết kế thiệp'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
