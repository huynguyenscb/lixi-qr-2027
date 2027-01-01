import 'package:flutter/material.dart';

enum CanvasLayerType { photo, qrCard, text, sticker }

enum PhotoFrameStyle { rounded, circle, arch, goldBorder }

enum QrCardStyle { redGold, minimalWhite, goldRoyal }

enum CardFontStyle { modern, serif, handwriting }

class CanvasLayer {
  const CanvasLayer({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.width = 160.0,
    this.height = 160.0,
    this.locked = false,
    // Photo
    this.imagePath,
    this.photoFrame = PhotoFrameStyle.goldBorder,
    // QR Card
    this.qrCardStyle = QrCardStyle.redGold,
    this.showAccountNumber = true,
    this.showAccountName = true,
    // Text
    this.text,
    this.fontSize = 20.0,
    this.colorValue = 0xFFFFE082,
    this.fontStyle = CardFontStyle.serif,
    this.textAlign = TextAlign.center,
    this.hasShadow = true,
    // Sticker
    this.stickerPath,
  });

  final String id;
  final CanvasLayerType type;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final double width;
  final double height;
  final bool locked;

  final String? imagePath;
  final PhotoFrameStyle photoFrame;

  final QrCardStyle qrCardStyle;
  final bool showAccountNumber;
  final bool showAccountName;

  final String? text;
  final double fontSize;
  final int colorValue;
  final CardFontStyle fontStyle;
  final TextAlign textAlign;
  final bool hasShadow;

  final String? stickerPath;

  CanvasLayer copyWith({
    String? id,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    double? width,
    double? height,
    bool? locked,
    String? imagePath,
    PhotoFrameStyle? photoFrame,
    QrCardStyle? qrCardStyle,
    bool? showAccountNumber,
    bool? showAccountName,
    String? text,
    double? fontSize,
    int? colorValue,
    CardFontStyle? fontStyle,
    TextAlign? textAlign,
    bool? hasShadow,
    String? stickerPath,
  }) {
    return CanvasLayer(
      id: id ?? this.id,
      type: type,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      width: width ?? this.width,
      height: height ?? this.height,
      locked: locked ?? this.locked,
      imagePath: imagePath ?? this.imagePath,
      photoFrame: photoFrame ?? this.photoFrame,
      qrCardStyle: qrCardStyle ?? this.qrCardStyle,
      showAccountNumber: showAccountNumber ?? this.showAccountNumber,
      showAccountName: showAccountName ?? this.showAccountName,
      text: text ?? this.text,
      fontSize: fontSize ?? this.fontSize,
      colorValue: colorValue ?? this.colorValue,
      fontStyle: fontStyle ?? this.fontStyle,
      textAlign: textAlign ?? this.textAlign,
      hasShadow: hasShadow ?? this.hasShadow,
      stickerPath: stickerPath ?? this.stickerPath,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'width': width,
        'height': height,
        'locked': locked,
        'imagePath': imagePath,
        'photoFrame': photoFrame.name,
        'qrCardStyle': qrCardStyle.name,
        'showAccountNumber': showAccountNumber,
        'showAccountName': showAccountName,
        'text': text,
        'fontSize': fontSize,
        'colorValue': colorValue,
        'fontStyle': fontStyle.name,
        'textAlign': textAlign.name,
        'hasShadow': hasShadow,
        'stickerPath': stickerPath,
      };

  factory CanvasLayer.fromJson(Map<String, dynamic> json) {
    return CanvasLayer(
      id: json['id'] as String,
      type: CanvasLayerType.values.byName(json['type'] as String),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      width: (json['width'] as num?)?.toDouble() ?? 160.0,
      height: (json['height'] as num?)?.toDouble() ?? 160.0,
      locked: (json['locked'] as bool?) ?? false,
      imagePath: json['imagePath'] as String?,
      photoFrame: PhotoFrameStyle.values.firstWhere(
        (e) => e.name == json['photoFrame'],
        orElse: () => PhotoFrameStyle.goldBorder,
      ),
      qrCardStyle: QrCardStyle.values.firstWhere(
        (e) => e.name == json['qrCardStyle'],
        orElse: () => QrCardStyle.redGold,
      ),
      showAccountNumber: (json['showAccountNumber'] as bool?) ?? true,
      showAccountName: (json['showAccountName'] as bool?) ?? true,
      text: json['text'] as String?,
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 20.0,
      colorValue: (json['colorValue'] as int?) ?? 0xFFFFE082,
      fontStyle: CardFontStyle.values.firstWhere(
        (e) => e.name == json['fontStyle'],
        orElse: () => CardFontStyle.serif,
      ),
      textAlign: TextAlign.values.firstWhere(
        (e) => e.name == json['textAlign'],
        orElse: () => TextAlign.center,
      ),
      hasShadow: (json['hasShadow'] as bool?) ?? true,
      stickerPath: json['stickerPath'] as String?,
    );
  }
}
