import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/canvas_layer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/qr_card_widget.dart';

class LayerItemWidget extends StatelessWidget {
  const LayerItemWidget({
    super.key,
    required this.layer,
    required this.qrConfig,
    required this.isSelected,
    required this.isExporting,
    required this.onTap,
    required this.onGestureStart,
    required this.onGestureUpdate,
    required this.onGestureEnd,
  });

  final CanvasLayer layer;
  final QrConfig qrConfig;
  final bool isSelected;
  final bool isExporting;
  final VoidCallback onTap;
  final VoidCallback onGestureStart;
  final void Function(Offset delta, double scaleFactor, double rotationDelta)
      onGestureUpdate;
  final VoidCallback onGestureEnd;

  @override
  Widget build(BuildContext context) {
    final w = layer.width;
    final h = layer.height;
    final isUnsafeQr = layer.type == CanvasLayerType.qrCard &&
        (layer.width * layer.scale) < AppConstants.minSafeQrSize;

    return Positioned(
      left: layer.x - w / 2,
      top: layer.y - h / 2,
      width: w,
      height: h,
      child: Transform.rotate(
        angle: layer.rotation,
        child: Transform.scale(
          scale: layer.scale,
          child: _LayerGestureBox(
            locked: layer.locked || isExporting,
            onTap: onTap,
            onGestureStart: onGestureStart,
            onGestureUpdate: onGestureUpdate,
            onGestureEnd: onGestureEnd,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(child: _buildContent(isUnsafeQr)),
                if (isSelected && !isExporting)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: layer.locked
                                ? Colors.amber
                                : (isUnsafeQr ? Colors.deepOrange : Colors.cyanAccent),
                            width: 1.8,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                if (isSelected && !isExporting && layer.locked)
                  const Positioned(
                    top: -10,
                    right: -10,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: Colors.amber,
                      child: Icon(Icons.lock, size: 12, color: Colors.black87),
                    ),
                  ),
                if (!isExporting && isUnsafeQr)
                  Positioned(
                    bottom: -24,
                    left: -20,
                    right: -20,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.deepOrange,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'QR hơi nhỏ, hãy phóng to!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(bool isUnsafeQr) {
    switch (layer.type) {
      case CanvasLayerType.qrCard:
        return FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: layer.width,
            child: QrCardWidget(
              qrConfig: qrConfig,
              style: layer.qrCardStyle,
              showAccountNumber: layer.showAccountNumber,
              showAccountName: layer.showAccountName,
              isUnsafeSize: isUnsafeQr,
            ),
          ),
        );

      case CanvasLayerType.photo:
        final path = layer.imagePath;
        if (path == null || path.isEmpty) {
          return const DecoratedBox(
            decoration: BoxDecoration(color: Colors.black26),
            child: Icon(Icons.photo, color: Colors.white70),
          );
        }
        final img = Image.file(File(path), fit: BoxFit.cover);
        return switch (layer.photoFrame) {
          PhotoFrameStyle.circle => Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF8C846), width: 3),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
              ),
              child: ClipOval(child: img),
            ),
          PhotoFrameStyle.arch => Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(999),
                  bottom: Radius.circular(18),
                ),
                border: Border.all(color: const Color(0xFFF8C846), width: 3),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(999),
                  bottom: Radius.circular(15),
                ),
                child: img,
              ),
            ),
          PhotoFrameStyle.rounded => ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: img,
            ),
          PhotoFrameStyle.goldBorder => Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFF8C846), width: 3.5),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: img,
              ),
            ),
        };

      case CanvasLayerType.text:
        final baseColor = Color(layer.colorValue);
        final TextStyle textStyle = switch (layer.fontStyle) {
          CardFontStyle.serif => GoogleFonts.playfairDisplay(
              fontSize: layer.fontSize,
              fontWeight: FontWeight.w700,
              color: baseColor,
              height: 1.25,
            ),
          CardFontStyle.handwriting => GoogleFonts.dancingScript(
              fontSize: layer.fontSize + 4,
              fontWeight: FontWeight.w700,
              color: baseColor,
              height: 1.2,
            ),
          CardFontStyle.modern => GoogleFonts.beVietnamPro(
              fontSize: layer.fontSize,
              fontWeight: FontWeight.w700,
              color: baseColor,
              height: 1.3,
            ),
        };
        return Center(
          child: Text(
            layer.text ?? '',
            textAlign: layer.textAlign,
            style: textStyle.copyWith(
              shadows: layer.hasShadow
                  ? [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
          ),
        );

      case CanvasLayerType.sticker:
        final path = layer.stickerPath;
        if (path == null || path.isEmpty) return const SizedBox.shrink();
        return SvgPicture.asset(path, fit: BoxFit.contain);
    }
  }
}

class _LayerGestureBox extends StatefulWidget {
  const _LayerGestureBox({
    required this.locked,
    required this.onTap,
    required this.onGestureStart,
    required this.onGestureUpdate,
    required this.onGestureEnd,
    required this.child,
  });

  final bool locked;
  final VoidCallback onTap;
  final VoidCallback onGestureStart;
  final void Function(Offset delta, double scaleFactor, double rotationDelta)
      onGestureUpdate;
  final VoidCallback onGestureEnd;
  final Widget child;

  @override
  State<_LayerGestureBox> createState() => _LayerGestureBoxState();
}

class _LayerGestureBoxState extends State<_LayerGestureBox> {
  double _prevScale = 1.0;
  double _prevRotation = 0.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: widget.onTap,
      onScaleStart: (_) {
        widget.onTap();
        if (widget.locked) return;
        _prevScale = 1.0;
        _prevRotation = 0.0;
        widget.onGestureStart();
      },
      onScaleUpdate: (details) {
        if (widget.locked) return;
        final scaleDelta = details.scale / _prevScale;
        final rotationDelta = details.rotation - _prevRotation;
        _prevScale = details.scale;
        _prevRotation = details.rotation;
        widget.onGestureUpdate(details.focalPointDelta, scaleDelta, rotationDelta);
      },
      onScaleEnd: (_) {
        if (widget.locked) return;
        widget.onGestureEnd();
      },
      child: widget.child,
    );
  }
}
