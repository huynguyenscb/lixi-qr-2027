import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/canvas_layer.dart';

class CardProject {
  const CardProject({
    required this.id,
    required this.name,
    required this.templateId,
    required this.qrConfig,
    required this.layers,
    required this.updatedAtIso,
  });

  final String id;
  final String name;
  final String templateId;
  final QrConfig qrConfig;
  final List<CanvasLayer> layers;
  final String updatedAtIso;

  CardProject copyWith({
    String? name,
    String? templateId,
    QrConfig? qrConfig,
    List<CanvasLayer>? layers,
    String? updatedAtIso,
  }) {
    return CardProject(
      id: id,
      name: name ?? this.name,
      templateId: templateId ?? this.templateId,
      qrConfig: qrConfig ?? this.qrConfig,
      layers: layers ?? this.layers,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'templateId': templateId,
        'qrConfig': qrConfig.toJson(),
        'layers': layers.map((l) => l.toJson()).toList(),
        'updatedAtIso': updatedAtIso,
      };

  factory CardProject.fromJson(Map<String, dynamic> json) => CardProject(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Thiệp Tết 2027',
        templateId: (json['templateId'] as String?) ?? 'red_royal',
        qrConfig: QrConfig.fromJson(json['qrConfig'] as Map<String, dynamic>),
        layers: (json['layers'] as List<dynamic>)
            .map((e) => CanvasLayer.fromJson(e as Map<String, dynamic>))
            .toList(),
        updatedAtIso: (json['updatedAtIso'] as String?) ??
            DateTime.now().toIso8601String(),
      );
}
