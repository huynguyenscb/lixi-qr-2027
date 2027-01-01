import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/models/card_project.dart';
import 'package:lixi_qr_2027/core/models/qr_config.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/canvas_layer.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';
import 'package:uuid/uuid.dart';

class CanvasEditorState {
  const CanvasEditorState({
    required this.projectId,
    required this.projectName,
    required this.templateId,
    required this.qrConfig,
    required this.layers,
    this.selectedLayerId,
    this.showLockScreenGuide = false,
    this.undoStack = const [],
    this.redoStack = const [],
  });

  final String projectId;
  final String projectName;
  final String templateId;
  final QrConfig qrConfig;
  final List<CanvasLayer> layers;
  final String? selectedLayerId;
  final bool showLockScreenGuide;
  final List<List<CanvasLayer>> undoStack;
  final List<List<CanvasLayer>> redoStack;

  CanvasLayer? get selectedLayer {
    if (selectedLayerId == null) return null;
    for (final l in layers) {
      if (l.id == selectedLayerId) return l;
    }
    return null;
  }

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  CanvasEditorState copyWith({
    String? projectId,
    String? projectName,
    String? templateId,
    QrConfig? qrConfig,
    List<CanvasLayer>? layers,
    String? selectedLayerId,
    bool clearSelection = false,
    bool? showLockScreenGuide,
    List<List<CanvasLayer>>? undoStack,
    List<List<CanvasLayer>>? redoStack,
  }) {
    return CanvasEditorState(
      projectId: projectId ?? this.projectId,
      projectName: projectName ?? this.projectName,
      templateId: templateId ?? this.templateId,
      qrConfig: qrConfig ?? this.qrConfig,
      layers: layers ?? this.layers,
      selectedLayerId:
          clearSelection ? null : (selectedLayerId ?? this.selectedLayerId),
      showLockScreenGuide: showLockScreenGuide ?? this.showLockScreenGuide,
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
    );
  }

  CardProject toProject() => CardProject(
        id: projectId,
        name: projectName,
        templateId: templateId,
        qrConfig: qrConfig,
        layers: layers,
        updatedAtIso: DateTime.now().toIso8601String(),
      );
}

class CanvasEditorController extends StateNotifier<CanvasEditorState> {
  CanvasEditorController() : super(_createInitialState());

  static const _uuid = Uuid();
  static const int _maxHistory = 25;

  static CanvasEditorState _createInitialState() {
    const defaultQr = QrConfig(
      bankCode: 'VCB',
      bankShortName: 'Vietcombank',
      bankBin: '970436',
      accountNumber: '0123456789',
      accountName: 'NGUYEN VAN A',
      greetingMemo: 'Chúc mừng năm mới 2027 an khang thịnh vượng',
    );
    return CanvasEditorState(
      projectId: _uuid.v4(),
      projectName: 'Thiệp Lì Xì Tết 2027',
      templateId: TetTemplate.builtIns.first.id,
      qrConfig: defaultQr,
      layers: _defaultLayers(TetTemplate.builtIns.first),
    );
  }

  static List<CanvasLayer> _defaultLayers(TetTemplate template) {
    return [
      CanvasLayer(
        id: _uuid.v4(),
        type: CanvasLayerType.sticker,
        stickerPath: 'assets/stickers/long_den.svg',
        x: 56,
        y: 165,
        width: 72,
        height: 72,
      ),
      CanvasLayer(
        id: _uuid.v4(),
        type: CanvasLayerType.sticker,
        stickerPath: 'assets/stickers/hoa_mai.svg',
        x: AppConstants.canvasWidth - 58,
        y: 170,
        width: 68,
        height: 68,
      ),
      CanvasLayer(
        id: _uuid.v4(),
        type: CanvasLayerType.text,
        text: 'XUÂN ĐINH MÙI 2027',
        x: AppConstants.canvasWidth / 2,
        y: 235,
        width: 300,
        height: 46,
        fontSize: 22,
        colorValue: template.textColor.toARGB32(),
        fontStyle: CardFontStyle.serif,
      ),
      CanvasLayer(
        id: _uuid.v4(),
        type: CanvasLayerType.qrCard,
        x: AppConstants.canvasWidth / 2,
        y: 440,
        width: 224,
        height: 290,
        qrCardStyle: QrCardStyle.redGold,
      ),
      CanvasLayer(
        id: _uuid.v4(),
        type: CanvasLayerType.text,
        text: 'Chúc Mừng Năm Mới\nAn Khang Thịnh Vượng — Vạn Sự Như Ý',
        x: AppConstants.canvasWidth / 2,
        y: 655,
        width: 310,
        height: 68,
        fontSize: 15,
        colorValue: template.textColor.toARGB32(),
        fontStyle: CardFontStyle.modern,
      ),
    ];
  }

  void startNewWithQr(QrConfig qrConfig, {String templateId = 'red_royal'}) {
    final template = TetTemplate.byId(templateId);
    state = CanvasEditorState(
      projectId: _uuid.v4(),
      projectName: 'Thiệp ${qrConfig.bankShortName} 2027',
      templateId: template.id,
      qrConfig: qrConfig,
      layers: _defaultLayers(template),
    );
  }

  void loadProject(CardProject project) {
    state = CanvasEditorState(
      projectId: project.id,
      projectName: project.name,
      templateId: project.templateId,
      qrConfig: project.qrConfig,
      layers: List<CanvasLayer>.from(project.layers),
    );
  }

  void updateQrConfig(QrConfig qrConfig) {
    state = state.copyWith(qrConfig: qrConfig);
  }

  void setTemplate(String templateId) {
    final template = TetTemplate.byId(templateId);
    state = state.copyWith(templateId: template.id);
  }

  void toggleLockScreenGuide() {
    state = state.copyWith(showLockScreenGuide: !state.showLockScreenGuide);
  }

  void selectLayer(String? id) {
    if (id == null) {
      state = state.copyWith(clearSelection: true);
    } else {
      state = state.copyWith(selectedLayerId: id);
    }
  }

  void _pushHistory(List<CanvasLayer> newLayers, {String? selectId}) {
    final history = [...state.undoStack, List<CanvasLayer>.from(state.layers)];
    if (history.length > _maxHistory) history.removeAt(0);
    state = state.copyWith(
      layers: newLayers,
      undoStack: history,
      redoStack: const [],
      selectedLayerId: selectId ?? state.selectedLayerId,
    );
  }

  void commitUndoSnapshot() {
    final history = [...state.undoStack, List<CanvasLayer>.from(state.layers)];
    if (history.length > _maxHistory) history.removeAt(0);
    state = state.copyWith(undoStack: history, redoStack: const []);
  }

  void updateLayer(CanvasLayer updated, {bool recordHistory = false}) {
    final next = state.layers
        .map((l) => l.id == updated.id ? updated : l)
        .toList(growable: false);
    if (recordHistory) {
      _pushHistory(next, selectId: updated.id);
    } else {
      state = state.copyWith(layers: next);
    }
  }

  void addPhotoLayer(String imagePath) {
    final layer = CanvasLayer(
      id: _uuid.v4(),
      type: CanvasLayerType.photo,
      imagePath: imagePath,
      x: AppConstants.canvasWidth / 2,
      y: 280,
      width: 150,
      height: 150,
      photoFrame: PhotoFrameStyle.goldBorder,
    );
    _pushHistory([...state.layers, layer], selectId: layer.id);
  }

  void addTextLayer(String text) {
    final template = TetTemplate.byId(state.templateId);
    final layer = CanvasLayer(
      id: _uuid.v4(),
      type: CanvasLayerType.text,
      text: text,
      x: AppConstants.canvasWidth / 2,
      y: 300,
      width: 280,
      height: 60,
      fontSize: 20,
      colorValue: template.textColor.toARGB32(),
      fontStyle: CardFontStyle.serif,
    );
    _pushHistory([...state.layers, layer], selectId: layer.id);
  }

  void addStickerLayer(String stickerPath) {
    final layer = CanvasLayer(
      id: _uuid.v4(),
      type: CanvasLayerType.sticker,
      stickerPath: stickerPath,
      x: AppConstants.canvasWidth / 2,
      y: 250,
      width: 84,
      height: 84,
    );
    _pushHistory([...state.layers, layer], selectId: layer.id);
  }

  void bringForward(String id) {
    final list = List<CanvasLayer>.from(state.layers);
    final idx = list.indexWhere((l) => l.id == id);
    if (idx < 0 || idx >= list.length - 1) return;
    final item = list.removeAt(idx);
    list.insert(idx + 1, item);
    _pushHistory(list, selectId: id);
  }

  void sendBackward(String id) {
    final list = List<CanvasLayer>.from(state.layers);
    final idx = list.indexWhere((l) => l.id == id);
    if (idx <= 0) return;
    final item = list.removeAt(idx);
    list.insert(idx - 1, item);
    _pushHistory(list, selectId: id);
  }

  void toggleLock(String id) {
    final target = state.layers.firstWhere((l) => l.id == id);
    updateLayer(target.copyWith(locked: !target.locked), recordHistory: true);
  }

  void deleteLayer(String id) {
    final target = state.layers.firstWhere((l) => l.id == id);
    // Giữ lại khối QR chính (người dùng chỉ nên di chuyển/ẩn STK thay vì xóa nhầm)
    if (target.type == CanvasLayerType.qrCard) return;
    final next = state.layers.where((l) => l.id != id).toList(growable: false);
    final history = [...state.undoStack, List<CanvasLayer>.from(state.layers)];
    state = state.copyWith(
      layers: next,
      undoStack: history,
      redoStack: const [],
      clearSelection: true,
    );
  }

  void undo() {
    if (state.undoStack.isEmpty) return;
    final previous = state.undoStack.last;
    final newUndo = state.undoStack.sublist(0, state.undoStack.length - 1);
    final newRedo = [...state.redoStack, List<CanvasLayer>.from(state.layers)];
    state = state.copyWith(
      layers: previous,
      undoStack: newUndo,
      redoStack: newRedo,
      clearSelection: true,
    );
  }

  void redo() {
    if (state.redoStack.isEmpty) return;
    final next = state.redoStack.last;
    final newRedo = state.redoStack.sublist(0, state.redoStack.length - 1);
    final newUndo = [...state.undoStack, List<CanvasLayer>.from(state.layers)];
    state = state.copyWith(
      layers: next,
      undoStack: newUndo,
      redoStack: newRedo,
      clearSelection: true,
    );
  }

  void resetLayout() {
    final template = TetTemplate.byId(state.templateId);
    _pushHistory(_defaultLayers(template));
  }
}

final canvasEditorProvider =
    StateNotifierProvider<CanvasEditorController, CanvasEditorState>((ref) {
  return CanvasEditorController();
});
