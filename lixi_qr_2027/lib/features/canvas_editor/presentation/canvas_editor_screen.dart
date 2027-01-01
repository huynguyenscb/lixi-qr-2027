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
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/canvas_layer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/layer_item_widget.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/lock_screen_safe_zone_overlay.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/template_background.dart';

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
              'Chọn nền thiệp Tết Đinh Mùi 2027',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: TetTemplate.builtIns.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final tpl = TetTemplate.builtIns[i];
                  final selected = tpl.id == currentId;
                  return GestureDetector(
                    onTap: () {
                      ref.read(canvasEditorProvider.notifier).setTemplate(tpl.id);
                      Navigator.pop(ctx);
                    },
                    child: SizedBox(
                      width: 82,
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected ? Colors.red : Colors.black12,
                                  width: selected ? 3 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: TemplateBackground(template: tpl),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            tpl.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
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
    final notifier = ref.read(canvasEditorProvider.notifier);
    final template = TetTemplate.byId(state.templateId);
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
              notifier.magicShuffle();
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
              child: const Text('Xuất'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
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
