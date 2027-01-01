import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lixi_qr_2027/core/services/wallpaper_service.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/lock_screen_safe_zone_overlay.dart';
import 'package:share_plus/share_plus.dart';

enum ExportAspectPreset {
  wallpaper('Màn hình khóa', 360 / 780),
  story('Story 9:16', 9 / 16),
  portrait('FB 4:5', 4 / 5),
  square('Vuông 1:1', 1.0);

  const ExportAspectPreset(this.label, this.ratio);
  final String label;
  final double ratio;
}

class ExportWallpaperScreen extends StatefulWidget {
  const ExportWallpaperScreen({super.key, required this.imageBytes});

  final Uint8List imageBytes;

  @override
  State<ExportWallpaperScreen> createState() => _ExportWallpaperScreenState();
}

class _ExportWallpaperScreenState extends State<ExportWallpaperScreen> {
  final _wallpaperService = WallpaperService();
  bool _busy = false;
  bool _showMockClock = true;
  ExportAspectPreset _aspect = ExportAspectPreset.wallpaper;

  Future<Uint8List> _renderSelectedAspect() async {
    if (_aspect == ExportAspectPreset.wallpaper) return widget.imageBytes;
    final codec = await ui.instantiateImageCodec(widget.imageBytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;

    const double outWidth = 1080;
    final double outHeight = (outWidth / _aspect.ratio).roundToDouble();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..isAntiAlias = true;

    // Nền đỏ sẫm hài hòa khi xuất sang khung rộng hơn (4:5, 1:1)
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, outWidth, outHeight),
      ui.Paint()..color = const Color(0xFF6B0E14),
    );

    final srcRatio = src.width / src.height;
    double dstW;
    double dstH;
    if (srcRatio > _aspect.ratio) {
      dstW = outWidth;
      dstH = outWidth / srcRatio;
    } else {
      dstH = outHeight;
      dstW = outHeight * srcRatio;
    }
    final dx = (outWidth - dstW) / 2;
    final dy = (outHeight - dstH) / 2;

    canvas.drawImageRect(
      src,
      ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      ui.Rect.fromLTWH(dx, dy, dstW, dstH),
      paint,
    );

    final picture = recorder.endRecording();
    final outImg = await picture.toImage(outWidth.toInt(), outHeight.toInt());
    final data = await outImg.toByteData(format: ui.ImageByteFormat.png);
    src.dispose();
    outImg.dispose();
    return data?.buffer.asUint8List() ?? widget.imageBytes;
  }

  Future<void> _saveGallery({bool showIosGuide = false}) async {
    setState(() => _busy = true);
    try {
      final bytes = await _renderSelectedAspect();
      await _wallpaperService.saveToGallery(bytes);
      if (!mounted) return;
      if (showIosGuide) {
        _showIosWallpaperGuideSheet();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu thiệp vào Thư viện ảnh!')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không lưu được ảnh: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setAndroidWallpaper(WallpaperTarget target) async {
    setState(() => _busy = true);
    try {
      await _wallpaperService.setAndroidWallpaper(widget.imageBytes, target: target);
      if (!mounted) return;
      final label = switch (target) {
        WallpaperTarget.lock => 'màn hình khóa',
        WallpaperTarget.home => 'màn hình chính',
        WallpaperTarget.both => 'cả hai màn hình',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã đặt thiệp làm hình nền $label thành công!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi đặt hình nền: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseAndroidTarget() async {
    final target = await showModalBottomSheet<WallpaperTarget>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Bạn muốn đặt làm hình nền ở đâu?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.lock_outline, color: Color(0xFFB71C1C)),
              title: const Text('Màn hình khóa (Khuyên dùng)'),
              subtitle: const Text('Khách đến nhà chỉ cần bấm sáng màn hình để quét'),
              onTap: () => Navigator.pop(ctx, WallpaperTarget.lock),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined, color: Color(0xFFB71C1C)),
              title: const Text('Màn hình chính'),
              onTap: () => Navigator.pop(ctx, WallpaperTarget.home),
            ),
            ListTile(
              leading: const Icon(Icons.smartphone_outlined, color: Color(0xFFB71C1C)),
              title: const Text('Cả hai màn hình'),
              onTap: () => Navigator.pop(ctx, WallpaperTarget.both),
            ),
          ],
        ),
      ),
    );

    if (target != null) {
      await _setAndroidWallpaper(target);
    }
  }

  Future<void> _shareImage() async {
    final bytes = await _renderSelectedAspect();
    final file = await _wallpaperService.saveBytesToTempPng(bytes, name: 'thiep_lixi_2027');
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Chúc Mừng Năm Mới Đinh Mùi 2027! Quét mã VietQR trên thiệp để gửi lì xì lấy hên nhé!',
    );
  }

  void _showIosWallpaperGuideSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text(
                  'Đã lưu ảnh! Đặt hình nền iPhone 3 bước:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _StepRow(step: '1', text: 'Mở ứng dụng Ảnh (Photos) và chọn ảnh thiệp Lì Xì QR 2027 vừa lưu.'),
            const _StepRow(step: '2', text: 'Bấm nút Chia sẻ (↑) ở góc dưới bên trái → chọn "Dùng làm hình nền".'),
            const _StepRow(step: '3', text: 'Tắt thu phóng quá sát để giữ đủ khoảng trắng quanh mã QR rồi bấm "Thêm".'),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đã hiểu'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAndroid = Platform.isAndroid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Xem trước & Đặt hình nền'),
        actions: [
          IconButton(
            tooltip: 'Bật/tắt đồng hồ mô phỏng',
            onPressed: () => setState(() => _showMockClock = !_showMockClock),
            icon: Icon(_showMockClock ? Icons.lock_clock : Icons.lock_clock_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: AspectRatio(
                  aspectRatio: _aspect.ratio,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B0E14),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.black87, width: 6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(
                          widget.imageBytes,
                          fit: _aspect == ExportAspectPreset.wallpaper
                              ? BoxFit.cover
                              : BoxFit.contain,
                        ),
                        if (_showMockClock && _aspect == ExportAspectPreset.wallpaper)
                          const LockScreenSafeZoneOverlay(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: ExportAspectPreset.values.map((preset) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(preset.label),
                    selected: _aspect == preset,
                    onSelected: (_) => setState(() => _aspect = preset),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.qr_code_scanner, size: 18, color: Color(0xFF8E0E17)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mẹo: Hãy lấy 1 điện thoại khác quét thử mã QR trên màn hình này để chắc chắn hiện đúng tên và câu chúc trước khi dùng.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isAndroid)
                    FilledButton.icon(
                      onPressed: _busy ? null : _chooseAndroidTarget,
                      icon: const Icon(Icons.wallpaper),
                      label: Text(_busy ? 'Đang xử lý...' : 'Đặt làm hình nền điện thoại ngay'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _saveGallery(showIosGuide: true),
                      icon: const Icon(Icons.save_alt),
                      label: Text(_busy ? 'Đang lưu...' : 'Lưu ảnh & Xem hướng dẫn đặt hình nền iPhone'),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (isAndroid)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : () => _saveGallery(showIosGuide: false),
                            icon: const Icon(Icons.download),
                            label: const Text('Lưu ảnh'),
                          ),
                        ),
                      if (isAndroid) const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _shareImage,
                          icon: const Icon(Icons.share_outlined),
                          label: const Text('Chia sẻ thiệp'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/wishes'),
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text('Lời cảm ơn'),
                        ),
                      ),
                    ],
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

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.text});
  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: const Color(0xFFB71C1C),
            child: Text(step, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.35))),
        ],
      ),
    );
  }
}
