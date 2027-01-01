import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/services/connectivity_service.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:lixi_qr_2027/core/utils/vietnam_text_normalizer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/wishes/data/ai_wish_service.dart';
import 'package:lixi_qr_2027/features/wishes/data/wish_repository.dart';
import 'package:share_plus/share_plus.dart';

class WishesScreen extends ConsumerStatefulWidget {
  const WishesScreen({super.key});

  @override
  ConsumerState<WishesScreen> createState() => _WishesScreenState();
}

class _WishesScreenState extends ConsumerState<WishesScreen> {
  String _selectedRole = 'khach_den_nha';
  String _selectedStyle = 'am_ap';
  int _tabIndex = 0; // 0 = Cảm ơn nhận lì xì, 1 = Lời chúc Tết (thiệp/QR)
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String _currentSuggestion = '';
  String _sourceLabel = 'Kho mẫu Offline';
  bool _generating = false;
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _pickOffline());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickOffline() async {
    final repo = ref.read(wishRepositoryProvider);
    final data = await repo.load();
    String text;

    if (_tabIndex == 0) {
      final list = await repo.getThankYouReplies(
        role: _selectedRole,
        style: _selectedStyle,
      );
      text = list[_rng.nextInt(list.length)].text;
    } else {
      final exact = data.cardGreetings
          .where((w) => w.role == _selectedRole || w.role == 'all')
          .toList();
      final pool = exact.isNotEmpty ? exact : data.cardGreetings;
      text = pool[_rng.nextInt(pool.length)].text;
    }

    if (!mounted) return;
    setState(() {
      _currentSuggestion = text;
      _sourceLabel = 'Kho mẫu Offline';
    });
  }

  Future<void> _generateWithAiOrFallback() async {
    final isOnline = ref.read(isOnlineProvider).valueOrNull ?? false;
    final aiService = ref.read(aiWishServiceProvider);

    if (!isOnline || !aiService.isConfigured) {
      await _pickOffline();
      if (!mounted) return;
      if (!aiService.isConfigured) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa gắn URL Cloudflare Worker AI — đã gợi ý từ kho mẫu Offline.'),
          ),
        );
      }
      return;
    }

    setState(() => _generating = true);
    final result = await aiService.generateWish(
      kind: _tabIndex == 0 ? 'thank_you' : 'greeting',
      role: _selectedRole,
      style: _selectedStyle,
      recipientName: _nameCtrl.text,
      note: _noteCtrl.text,
    );
    if (!mounted) return;
    setState(() => _generating = false);

    if (result != null && result.isNotEmpty) {
      setState(() {
        _currentSuggestion = result;
        _sourceLabel = 'AI Online cá nhân hóa';
      });
    } else {
      await _pickOffline();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mạng chậm / lỗi AI — đã tự động chuyển sang kho mẫu Offline.')),
      );
    }
  }

  Future<void> _copy() async {
    if (_currentSuggestion.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _currentSuggestion));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép lời chúc!')),
    );
  }

  void _applyToQr() {
    if (_currentSuggestion.isEmpty) return;
    final editor = ref.read(canvasEditorProvider);
    ref.read(canvasEditorProvider.notifier).updateQrConfig(
          editor.qrConfig.copyWith(greetingMemo: _currentSuggestion.replaceAll('\n', ' ')),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã cập nhật câu chúc vào nội dung mã VietQR hiện tại!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? false;
    final favorites = ref.watch(favoriteWishesProvider).valueOrNull ?? const [];
    final isFavorite = favorites.contains(_currentSuggestion.trim());
    final aiConfigured = ref.read(aiWishServiceProvider).isConfigured;
    final canUseAi = isOnline && aiConfigured;
    final qrMemoPreview = VietnamTextNormalizer.toQrMemo(
      _currentSuggestion.replaceAll('\n', ' '),
      maxLength: AppConstants.maxQrMemoLength,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gợi ý Lời chúc & Cảm ơn'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Chip(
              avatar: Icon(
                canUseAi ? Icons.cloud_done_outlined : Icons.offline_pin_outlined,
                size: 16,
                color: canUseAi ? Colors.green.shade700 : Colors.brown.shade700,
              ),
              label: Text(
                canUseAi
                    ? 'Online (AI sẵn sàng)'
                    : (isOnline ? 'Online (Dùng kho sẵn)' : 'Offline'),
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, icon: Icon(Icons.volunteer_activism_outlined), label: Text('Cảm ơn lì xì')),
              ButtonSegment(value: 1, icon: Icon(Icons.card_giftcard_outlined), label: Text('Lời chúc Tết')),
            ],
            selected: {_tabIndex},
            onSelectionChanged: (s) {
              setState(() => _tabIndex = s.first);
              _pickOffline();
            },
          ),
          const SizedBox(height: 16),

          const Text('Đối tượng người gửi / người nhận', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: AppConstants.roles
                .map(
                  (r) => ChoiceChip(
                    label: Text(r.label),
                    selected: _selectedRole == r.id,
                    onSelected: (_) {
                      setState(() => _selectedRole = r.id);
                      _pickOffline();
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),

          const Text('Phong cách câu chúc', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AppConstants.wishStyles
                .map(
                  (s) => ChoiceChip(
                    label: Text(s.label),
                    selected: _selectedStyle == s.id,
                    onSelected: (_) {
                      setState(() => _selectedStyle = s.id);
                      _pickOffline();
                    },
                  ),
                )
                .toList(),
          ),

          if (canUseAi) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên / xưng hô (tùy chọn cho AI)',
                hintText: 'VD: Bác Hai, Sếp Minh, Nhỏ bạn thân',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Ghi chú nhỏ (tùy chọn)',
                hintText: 'VD: mới mua nhà, chúc sớm lấy chồng',
              ),
            ),
          ],

          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _sourceLabel.startsWith('AI')
                              ? Colors.green.shade50
                              : const Color(0xFFFFF0D4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _sourceLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _sourceLabel.startsWith('AI')
                                ? Colors.green.shade800
                                : const Color(0xFF8E0E17),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: isFavorite ? 'Bỏ yêu thích' : 'Lưu yêu thích offline',
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite ? const Color(0xFFC62828) : Colors.black38,
                          size: 21,
                        ),
                        onPressed: _currentSuggestion.trim().isEmpty
                            ? null
                            : () async {
                                HapticFeedback.selectionClick();
                                await ref
                                    .read(storageServiceProvider)
                                    .toggleFavoriteWish(_currentSuggestion);
                                ref.invalidate(favoriteWishesProvider);
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    _generating
                        ? 'Đang soạn câu chúc Tết 2027 riêng cho bạn...'
                        : (_currentSuggestion.isEmpty
                            ? 'Bấm nút bên dưới để lấy gợi ý.'
                            : _currentSuggestion),
                    style: const TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w500),
                  ),
                  if (_tabIndex == 1 && qrMemoPreview.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Xem trước nội dung VietQR (${qrMemoPreview.length}/${AppConstants.maxQrMemoLength}): $qrMemoPreview',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF8E0E17),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _copy,
                        icon: const Icon(Icons.copy, size: 17),
                        label: const Text('Sao chép'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _currentSuggestion.isEmpty
                            ? null
                            : () => Share.share(_currentSuggestion),
                        icon: const Icon(Icons.send_outlined, size: 17),
                        label: const Text('Gửi'),
                      ),
                      if (_tabIndex == 1)
                        OutlinedButton.icon(
                          onPressed: _applyToQr,
                          icon: const Icon(Icons.qr_code_2, size: 17),
                          label: const Text('Dùng cho QR'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (canUseAi)
            FilledButton.icon(
              onPressed: _generating ? null : _generateWithAiOrFallback,
              icon: const Icon(Icons.auto_awesome),
              label: Text(_generating ? 'Đang tạo...' : 'Tạo câu chúc riêng bằng AI'),
            ),
          if (canUseAi) const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _generating ? null : _pickOffline,
            icon: const Icon(Icons.refresh),
            label: const Text('Đổi câu khác từ kho Offline'),
          ),
          if (favorites.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Câu chúc đã yêu thích (${favorites.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 8),
            ...favorites.map(
              (fav) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      fav,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                    trailing: IconButton(
                      tooltip: 'Xóa khỏi yêu thích',
                      icon: const Icon(Icons.favorite, color: Color(0xFFC62828), size: 20),
                      onPressed: () async {
                        await ref.read(storageServiceProvider).toggleFavoriteWish(fav);
                        ref.invalidate(favoriteWishesProvider);
                      },
                    ),
                    onTap: () => setState(() {
                      _currentSuggestion = fav;
                      _sourceLabel = 'Đã lưu yêu thích';
                    }),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
