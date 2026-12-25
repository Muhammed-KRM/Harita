import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Düzenleme araç çubuğu ve cetvel durum modeli.
class EditorState {
  final EditorTool activeTool;
  final String? movingPoiId;
  final (double x, double y)? rulerStart;
  final (double x, double y)? rulerEnd;

  const EditorState({
    this.activeTool = EditorTool.view,
    this.movingPoiId,
    this.rulerStart,
    this.rulerEnd,
  });

  EditorState copyWith({
    EditorTool? activeTool,
    Object? movingPoiId = _unset,
    Object? rulerStart = _unset,
    Object? rulerEnd = _unset,
  }) {
    return EditorState(
      activeTool: activeTool ?? this.activeTool,
      movingPoiId:
          movingPoiId == _unset ? this.movingPoiId : movingPoiId as String?,
      rulerStart: rulerStart == _unset
          ? this.rulerStart
          : rulerStart as (double x, double y)?,
      rulerEnd: rulerEnd == _unset
          ? this.rulerEnd
          : rulerEnd as (double x, double y)?,
    );
  }
}

const Object _unset = Object();

/// `view`, `addPin`, `movePin`, `ruler` araçlarını yöneten kontrolcü.
///
/// Kilit kuralı: [editLocked] `true` iken yazma araçları (`addPin`, `movePin`)
/// asla etkinleştirilmez; `ruler` (salt okunur ölçüm) ise her zaman açılabilir.
class EditModeController extends Notifier<EditorState> {
  @override
  EditorState build() => const EditorState();

  /// [editLocked] `true` ise `false` döner ve yazma aracı açılmaz.
  bool selectTool(EditorTool tool, {required bool editLocked}) {
    final isWriteTool = tool == EditorTool.addPin || tool == EditorTool.movePin;
    if (isWriteTool && editLocked) {
      return false;
    }

    if (tool != EditorTool.ruler) {
      state = state.copyWith(
        activeTool: tool,
        movingPoiId: tool == EditorTool.movePin ? state.movingPoiId : null,
        rulerStart: null,
        rulerEnd: null,
      );
    } else {
      state = state.copyWith(
        activeTool: EditorTool.ruler,
        movingPoiId: null,
      );
    }
    return true;
  }

  /// Belirli bir POI'yi taşıma moduna geçirir.
  bool startMovePoi(String poiId, {required bool editLocked}) {
    if (editLocked) return false;
    state = state.copyWith(
      activeTool: EditorTool.movePin,
      movingPoiId: poiId,
      rulerStart: null,
      rulerEnd: null,
    );
    return true;
  }

  /// Cetvel aracını aç/kapat.
  void toggleRuler() {
    if (state.activeTool == EditorTool.ruler) {
      resetToView();
    } else {
      state = state.copyWith(
        activeTool: EditorTool.ruler,
        movingPoiId: null,
        rulerStart: null,
        rulerEnd: null,
      );
    }
  }

  /// Cetvel noktası ekler: ilk tık başlangıç, ikinci tık bitiş, üçüncü tık sıfırlar.
  void pushRulerPoint(double x, double y) {
    if (state.rulerStart == null || state.rulerEnd != null) {
      state = state.copyWith(
        activeTool: EditorTool.ruler,
        rulerStart: (x, y),
        rulerEnd: null,
      );
    } else {
      state = state.copyWith(
        activeTool: EditorTool.ruler,
        rulerEnd: (x, y),
      );
    }
  }

  /// Aktif aracı iptal edip `view` moduna döner (`Esc` kısayolu ve Kilit anı).
  void resetToView() {
    state = const EditorState();
  }
}

final editModeControllerProvider =
    NotifierProvider<EditModeController, EditorState>(EditModeController.new);
