import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:lixi_qr_2027/core/services/vip_purchase_service.dart';
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/canvas_layer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/layer_item_widget.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/lock_screen_safe_zone_overlay.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/template_background.dart';
import 'package:lixi_qr_2027/features/vip/presentation/vip_paywall_sheet.dart';

class CanvasEditorScreen extends ConsumerStatefulWidget {
  const CanvasEditorScreen({super.key});

  @override
  ConsumerState<CanvasEditorScreen> createState() => _CanvasEditorScreenState();
}

class _CanvasEditorScreenState extends ConsumerState<CanvasEditorScreen> {
  final GlobalKey _canvasBoundaryKey = GlobalKey();
  bool _isExporting = false;
  bool _snapCenterX = false;

  Future<Uint8List?> _captureCanvasPng() async {
    final prevGuide = ref.read(canvasEditorProvider).showLockScreenGuide;
    if (prevGuide) {
      ref.read(canvasEditorProvider.notifier).toggleLockScreenGuide();
    }
    setState(() => _isExporting = true);
    await Future<void>.delayed(const Duration(milliseconds: 60));

    try {
      final boundary = _canvasBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
        if (prevGuide) {
          ref.read(canvasEditorProvider.notifier).toggleLockScreenGuide();
        }
      }
    }
  }

  Future<void> _saveAndGoExport() async {
    final state = ref.read(canvasEditorProvider);
    final activeTemplate = TetTemplate.byId(state.templateId);
    final vipUnlocked = ref.read(vipPurchaseProvider).isVipUnlocked;

    if (activeTemplate.isVip && !vipUnlocked) {
      final unlockedNow = await showVipPaywallSheet(context);
      if (!mounted || !unlockedNow) return;
    }

    await ref.read(storageServiceProvider).saveProject(state.toProject());
    ref.invalidate(savedProjectsProvider);

    final bytes = await _captureCanvasPng();
    if (!mounted) return;
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không xuất được ảnh thiệp, vui lòng thử lại.')),
      );
      return;
    }
    context.push('/export', extra: bytes);
  }

  Future<void> _pickAndAddPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 90,
    );
    if (file == null) return;
    ref.read(canvasEditorProvider.notifier).addPhotoLayer(file.path);
  }

  Future<void> _showAddOrEditTextDialog({CanvasLayer? existing}) async {
    final controller = TextEditingController(text: existing?.text ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Thêm lời chúc / chữ' : 'Sửa nội dung chữ'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Ví dụ: Gia đình An Khang — Xuân 2027',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Xong'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.isEmpty) return;
    final notifier = ref.read(canvasEditorProvider.notifier);
    if (existing == null) {
      notifier.addTextLayer(result);
    } else {
      notifier.updateLayer(existing.copyWith(text: result), recordHistory: true);
    }
  }

  void _showTemplatesSheet() {
    final currentId = ref.read(canvasEditorProvider).templateId;
    final activeCategory = TetTemplate.byId(currentId).category;
    final initialIndex = TetTemplateCategory.values.indexOf(activeCategory);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFFFFFBF3),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (_, sheetRef, __) {
          final vipState = sheetRef.watch(vipPurchaseProvider);
          final editorState = sheetRef.watch(canvasEditorProvider);
          final activeTpl = TetTemplate.byId(editorState.templateId);

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: DefaultTabController(
              length: TetTemplateCategory.values.length,
              initialIndex: initialIndex < 0 ? 0 : initialIndex,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kho 38 mẫu nền Tết 2027',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '8 mẫu Cơ bản miễn phí • 30 mẫu VIP (3 nhóm)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (vipState.isVipUnlocked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.green.shade300),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified,
                                  size: 14,
                                  color: Colors.green.shade700,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'VIP đã mở',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          FilledButton.icon(
                            onPressed: () => showVipPaywallSheet(ctx),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFB71C1C),
                              foregroundColor: const Color(0xFFFFE082),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.workspace_premium, size: 15),
                            label: Text(
                              'Mở VIP ${vipState.displayPrice}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: const Color(0xFFB71C1C),
                    unselectedLabelColor: Colors.black54,
                    indicatorColor: const Color(0xFFB71C1C),
                    labelStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                    tabs: TetTemplateCategory.values.map((cat) {
                      final count = TetTemplate.byCategory(cat).length;
                      return Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (cat.isVipGroup) ...[
                              Icon(
                                vipState.isVipUnlocked
                                    ? Icons.workspace_premium
                                    : Icons.lock_outline,
                                size: 14,
                                color: cat.isVipGroup
                                    ? const Color(0xFFC78612)
                                    : null,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text('${cat.label} ($count)'),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: TabBarView(
                      children: TetTemplateCategory.values.map((cat) {
                        final items = TetTemplate.byCategory(cat);
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.56,
                          ),
                          itemCount: items.length,
                          itemBuilder: (_, i) {
                            final tpl = items[i];
                            final selected = tpl.id == editorState.templateId;
                            final locked = tpl.isVip && !vipState.isVipUnlocked;

                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(canvasEditorProvider.notifier)
                                    .setTemplate(tpl.id);
                                Navigator.pop(ctx);
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: selected
                                              ? const Color(0xFFB71C1C)
                                              : Colors.black12,
                                          width: selected ? 3 : 1,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          TemplateBackground(template: tpl),
                                          if (tpl.isVip)
                                            Positioned(
                                              top: 6,
                                              right: 6,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: locked
                                                      ? const Color(0xDD1A1110)
                                                      : const Color(0xDD1B5E20),
                                                  borderRadius:
                                                      BorderRadius.circular(999),
                                                  border: Border.all(
                                                    color:
                                                        const Color(0xFFF8C846),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      locked
                                                          ? Icons
                                                              .workspace_premium
                                                          : Icons.check_circle,
                                                      size: 10,
                                                      color: const Color(
                                                          0xFFFFE082),
                                                    ),
                                                    const SizedBox(width: 2),
                                                    const Text(
                                                      'VIP',
                                                      style: TextStyle(
                                                        color:
                                                            Color(0xFFFFE082),
                                                        fontSize: 9,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          if (selected)
                                            Positioned(
                                              bottom: 6,
                                              left: 6,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(3),
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFFB71C1C),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.check,
                                                  size: 12,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    tpl.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: selected
                                          ? const Color(0xFFB71C1C)
                                          : Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  if (activeTpl.suggestedTitle != null)
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF3DD),
                        border: Border(top: BorderSide(color: Color(0xFFE7D3B3))),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Gợi ý: "${activeTpl.suggestedTitle}"',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF6B2018),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              onPressed: () {
                                ref
                                    .read(canvasEditorProvider.notifier)
                                    .applyTemplateSuggestedCopy();
                                Navigator.pop(ctx);
                              },
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.auto_fix_high, size: 15),
                              label: const Text(
                                'Áp câu chúc mẫu',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showStickersSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Thêm Sticker Tết 2027',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: AppConstants.stickers.length,
              itemBuilder: (_, i) {
                final s = AppConstants.stickers[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    ref.read(canvasEditorProvider.notifier).addStickerLayer(s.path);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SvgPicture.asset(s.path),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showQrStyleSheet(CanvasLayer layer) {
    final notifier = ref.read(canvasEditorProvider.notifier);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (_, ref, __) {
          final current = ref.watch(canvasEditorProvider).selectedLayer ?? layer;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tùy chỉnh khung mã VietQR',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Đỏ Vàng'),
                      selected: current.qrCardStyle == QrCardStyle.redGold,
                      onSelected: (_) => notifier.updateLayer(
                        current.copyWith(qrCardStyle: QrCardStyle.redGold),
                        recordHistory: true,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Tối giản'),
                      selected: current.qrCardStyle == QrCardStyle.minimalWhite,
                      onSelected: (_) => notifier.updateLayer(
                        current.copyWith(qrCardStyle: QrCardStyle.minimalWhite),
                        recordHistory: true,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Hoàng Kim'),
                      selected: current.qrCardStyle == QrCardStyle.goldRoyal,
                      onSelected: (_) => notifier.updateLayer(
                        current.copyWith(qrCardStyle: QrCardStyle.goldRoyal),
                        recordHistory: true,
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  title: const Text('Hiện tên chủ tài khoản'),
                  value: current.showAccountName,
                  onChanged: (v) => notifier.updateLayer(
                    current.copyWith(showAccountName: v),
                    recordHistory: true,
                  ),
                ),
                SwitchListTile(
                  title: const Text('Hiện số tài khoản trên hình nền'),
                  subtitle: const Text('Tắt đi để riêng tư hơn khi đặt màn hình khóa'),
                  value: current.showAccountNumber,
                  onChanged: (v) => notifier.updateLayer(
                    current.copyWith(showAccountNumber: v),
                    recordHistory: true,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showTextStyleSheet(CanvasLayer layer) {
    final notifier = ref.read(canvasEditorProvider.notifier);
    const palette = [
      Color(0xFFFFE082),
      Color(0xFFFFFFFF),
      Color(0xFF8E0E17),
      Color(0xFFD49B1A),
      Color(0xFFF8BBD0),
      Color(0xFF212121),
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (_, ref, __) {
          final current = ref.watch(canvasEditorProvider).selectedLayer ?? layer;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Kiểu chữ',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showAddOrEditTextDialog(existing: current);
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Sửa chữ'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Cổ điển'),
                      selected: current.fontStyle == CardFontStyle.serif,
                      onSelected: (_) => notifier.updateLayer(
                        current.copyWith(fontStyle: CardFontStyle.serif),
                        recordHistory: true,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Viết tay'),
                      selected: current.fontStyle == CardFontStyle.handwriting,
                      onSelected: (_) => notifier.updateLayer(
                        current.copyWith(fontStyle: CardFontStyle.handwriting),
                        recordHistory: true,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Hiện đại'),
                      selected: current.fontStyle == CardFontStyle.modern,
                      onSelected: (_) => notifier.updateLayer(
                        current.copyWith(fontStyle: CardFontStyle.modern),
                        recordHistory: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: palette
                      .map(
                        (c) => GestureDetector(
                          onTap: () => notifier.updateLayer(
                            current.copyWith(colorValue: c.toARGB32()),
                            recordHistory: true,
                          ),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: current.colorValue == c.toARGB32()
                                    ? Colors.red
                                    : Colors.black26,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _cyclePhotoFrame(CanvasLayer layer) {
    final values = PhotoFrameStyle.values;
    final next = values[(values.indexOf(layer.photoFrame) + 1) % values.length];
    ref
        .read(canvasEditorProvider.notifier)
        .updateLayer(layer.copyWith(photoFrame: next), recordHistory: true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(canvasEditorProvider);
    final vipState = ref.watch(vipPurchaseProvider);
    final notifier = ref.read(canvasEditorProvider.notifier);
    final template = TetTemplate.byId(state.templateId);
    final isLockedVipPreview = template.isVip && !vipState.isVipUnlocked;
    final selected = state.selectedLayer;
    CanvasLayer? qrLayer;
    for (final l in state.layers) {
      if (l.type == CanvasLayerType.qrCard) {
        qrLayer = l;
        break;
      }
    }
    final isQrTooSmall = qrLayer != null &&
        (qrLayer.width * qrLayer.scale) < AppConstants.minSafeQrSize;

    return Scaffold(
      backgroundColor: const Color(0xFF1F1614),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F1614),
        foregroundColor: Colors.white,
        title: const Text('Thiết kế thiệp', style: TextStyle(color: Colors.white, fontSize: 17)),
        actions: [
          IconButton(
            tooltip: 'Phối đẹp 1 chạm',
            onPressed: () {
              HapticFeedback.mediumImpact();
              notifier.magicShuffle(includeVip: vipState.isVipUnlocked);
            },
            icon: const Icon(Icons.auto_fix_high, color: Color(0xFFF8C846)),
          ),
          IconButton(
            tooltip: 'Hoàn tác',
            onPressed: state.canUndo ? notifier.undo : null,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Làm lại',
            onPressed: state.canRedo ? notifier.redo : null,
            icon: const Icon(Icons.redo),
          ),
          IconButton(
            tooltip: 'Xem vùng đồng hồ màn hình khóa',
            onPressed: notifier.toggleLockScreenGuide,
            icon: Icon(
              state.showLockScreenGuide ? Icons.lock_clock : Icons.lock_clock_outlined,
              color: state.showLockScreenGuide ? const Color(0xFFF8C846) : Colors.white70,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton(
              onPressed: _isExporting ? null : _saveAndGoExport,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF8C846),
                foregroundColor: const Color(0xFF5D1014),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              child: Text(isLockedVipPreview ? 'Mở VIP' : 'Xuất'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isLockedVipPreview && !_isExporting)
            Container(
              width: double.infinity,
              color: const Color(0xFF4A250A),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.workspace_premium,
                    color: Color(0xFFFFE082),
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Đang xem trước mẫu VIP — mở khóa trọn bộ 30 mẫu để xuất ảnh sắc nét.',
                      style: TextStyle(color: Color(0xFFFFF3D0), fontSize: 11.5),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        notifier.setTemplate(TetTemplate.freeTemplates.first.id),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Mẫu Free', style: TextStyle(fontSize: 11.5)),
                  ),
                  FilledButton(
                    onPressed: () => showVipPaywallSheet(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF8C846),
                      foregroundColor: const Color(0xFF5D1014),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text(
                      'Mở khóa',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          if (isQrTooSmall && !_isExporting)
            Container(
              width: double.infinity,
              color: const Color(0xFFB71C1C),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Color(0xFFFFE082), size: 17),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mã QR đang hơi nhỏ — hãy phóng to thêm để app ngân hàng quét nhạy hơn.',
                      style: TextStyle(color: Colors.white, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: GestureDetector(
              onTap: () => notifier.selectLayer(null),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: RepaintBoundary(
                      key: _canvasBoundaryKey,
                      child: SizedBox(
                        width: AppConstants.canvasWidth,
                        height: AppConstants.canvasHeight,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(_isExporting ? 0 : 18),
                          child: Stack(
                            children: [
                              Positioned.fill(child: TemplateBackground(template: template)),
                              if (_snapCenterX && !_isExporting)
                                Positioned(
                                  top: 0,
                                  bottom: 0,
                                  left: AppConstants.canvasWidth / 2 - 0.6,
                                  child: Container(
                                    width: 1.2,
                                    color: Colors.cyanAccent.withValues(alpha: 0.7),
                                  ),
                                ),
                              ...state.layers.map(
                                (layer) => LayerItemWidget(
                                  key: ValueKey(layer.id),
                                  layer: layer,
                                  qrConfig: state.qrConfig,
                                  isSelected: layer.id == state.selectedLayerId,
                                  isExporting: _isExporting,
                                  onTap: () => notifier.selectLayer(layer.id),
                                  onGestureStart: notifier.commitUndoSnapshot,
                                  onGestureUpdate: (delta, scaleFactor, rotDelta) {
                                    var nextX = layer.x + delta.dx;
                                    final centerX = AppConstants.canvasWidth / 2;
                                    final snapped = (nextX - centerX).abs() < 6;
                                    if (snapped) nextX = centerX;
                                    if (snapped != _snapCenterX) {
                                      if (snapped) HapticFeedback.selectionClick();
                                      setState(() => _snapCenterX = snapped);
                                    }
                                    final nextScale = (layer.scale * scaleFactor).clamp(0.4, 2.8);
                                    notifier.updateLayer(
                                      layer.copyWith(
                                        x: nextX,
                                        y: layer.y + delta.dy,
                                        scale: nextScale,
                                        rotation: layer.rotation + rotDelta,
                                      ),
                                    );
                                  },
                                  onGestureEnd: () {
                                    if (_snapCenterX) setState(() => _snapCenterX = false);
                                  },
                                ),
                              ),
                              if (isLockedVipPreview && !_isExporting)
                                IgnorePointer(
                                  child: Center(
                                    child: Transform.rotate(
                                      angle: -0.35,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.36),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: const Color(0xFFF8C846)
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                        child: const Text(
                                          'XEM TRƯỚC MẪU VIP',
                                          style: TextStyle(
                                            color: Color(0xFFFFE082),
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (state.showLockScreenGuide && !_isExporting)
                                const Positioned.fill(child: LockScreenSafeZoneOverlay()),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Thanh thao tác nhanh khi chọn 1 layer
          if (selected != null)
            Container(
              color: const Color(0xFF2D1E1B),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (selected.type == CanvasLayerType.qrCard)
                      _MiniChip(
                        icon: Icons.style,
                        label: 'Khung QR',
                        onTap: () => _showQrStyleSheet(selected),
                      ),
                    if (selected.type == CanvasLayerType.text)
                      _MiniChip(
                        icon: Icons.text_fields,
                        label: 'Font & Màu',
                        onTap: () => _showTextStyleSheet(selected),
                      ),
                    if (selected.type == CanvasLayerType.photo)
                      _MiniChip(
                        icon: Icons.crop_original,
                        label: 'Đổi khung ảnh',
                        onTap: () => _cyclePhotoFrame(selected),
                      ),
                    _MiniChip(
                      icon: Icons.flip_to_front,
                      label: 'Lên trên',
                      onTap: () => notifier.bringForward(selected.id),
                    ),
                    _MiniChip(
                      icon: Icons.flip_to_back,
                      label: 'Xuống dưới',
                      onTap: () => notifier.sendBackward(selected.id),
                    ),
                    if (selected.type != CanvasLayerType.qrCard)
                      _MiniChip(
                        icon: Icons.copy_outlined,
                        label: 'Nhân đôi',
                        onTap: () => notifier.duplicateLayer(selected.id),
                      ),
                    _MiniChip(
                      icon: selected.locked ? Icons.lock_open : Icons.lock_outline,
                      label: selected.locked ? 'Mở khóa' : 'Khóa',
                      onTap: () => notifier.toggleLock(selected.id),
                    ),
                    if (selected.type != CanvasLayerType.qrCard)
                      _MiniChip(
                        icon: Icons.delete_outline,
                        label: 'Xóa',
                        color: Colors.redAccent,
                        onTap: () => notifier.deleteLayer(selected.id),
                      ),
                  ],
                ),
              ),
            ),
          // Thanh công cụ chính phía dưới
          SafeArea(
            top: false,
            child: Container(
              color: const Color(0xFF150E0D),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ToolButton(icon: Icons.palette_outlined, label: 'Mẫu nền', onTap: _showTemplatesSheet),
                  _ToolButton(icon: Icons.add_photo_alternate_outlined, label: 'Ảnh nhà', onTap: _pickAndAddPhoto),
                  _ToolButton(icon: Icons.title, label: 'Thêm chữ', onTap: () => _showAddOrEditTextDialog()),
                  _ToolButton(icon: Icons.auto_awesome_outlined, label: 'Sticker', onTap: _showStickersSheet),
                  _ToolButton(
                    icon: Icons.qr_code_2,
                    label: 'Sửa QR',
                    onTap: () => context.push('/qr-setup?fromEditor=true'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFFFFE082), size: 22),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        backgroundColor: const Color(0xFF3E2925),
        side: BorderSide.none,
        avatar: Icon(icon, size: 16, color: color),
        label: Text(label, style: TextStyle(color: color, fontSize: 12)),
        onPressed: onTap,
      ),
    );
  }
}
