import 'dart:async';

import 'package:demirbogaz_app/core/command/undo_redo_controller.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/editor/edit_mode_controller.dart';
import 'package:demirbogaz_app/editor/poi_drag_handler.dart';
import 'package:demirbogaz_app/editor/poi_form_sheet.dart';
import 'package:demirbogaz_app/map/demirbogaz_map_view.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:demirbogaz_app/state/sync_providers.dart';
import 'package:demirbogaz_app/ui/screens/settings_sheet.dart';
import 'package:demirbogaz_app/ui/widgets/category_filter_chips.dart';
import 'package:demirbogaz_app/ui/widgets/edit_mode_banner.dart';
import 'package:demirbogaz_app/ui/widgets/floating_map_controls.dart';
import 'package:demirbogaz_app/ui/widgets/poi_detail_sheet.dart';
import 'package:demirbogaz_app/ui/widgets/sync_room_modal.dart';
import 'package:demirbogaz_app/ui/widgets/top_search_bar.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Demirboğaz v2 ana harita ekranı (`%90 harita / %10 yüzen arayüz`).
class MapHomeScreen extends ConsumerStatefulWidget {
  const MapHomeScreen({super.key});

  @override
  ConsumerState<MapHomeScreen> createState() => MapHomeScreenState();
}

class MapHomeScreenState extends ConsumerState<MapHomeScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  String? _selectedPoiId;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  /// Klavye kısayolundan çağrılır (`Ctrl+Z`).
  Future<void> triggerUndo() async {
    final undoRedo = ref.read(undoRedoControllerProvider);
    final result = await undoRedo.undo();
    if (!mounted) return;
    switch (result.outcome) {
      case UndoOutcome.success:
        if (result.inverseOp != null) {
          final originalOpId = result.inverseOp!.inverseOf ?? '';
          ref.read(syncManagerProvider).broadcastUndo(
                originalOpId,
                result.inverseOp!,
              );
        }
        _showSnack('Son işlem geri alındı.');
      case UndoOutcome.conflictOtherActor:
        _showSnack(
          'Bu nokta başka bir oyuncu tarafından güncellendiği için geri alınamadı.',
        );
      case UndoOutcome.empty:
        break;
    }
  }

  /// Klavye kısayolundan çağrılır (`Ctrl+Y` / `Ctrl+Shift+Z`).
  Future<void> triggerRedo() async {
    final undoRedo = ref.read(undoRedoControllerProvider);
    final reapplied = await undoRedo.redo();
    if (!mounted || reapplied == null) return;
    _showSnack('İşlem yeniden uygulandı.');
  }

  /// Klavye kısayolundan çağrılır (`Esc`).
  void cancelActiveTool() {
    ref.read(editModeControllerProvider.notifier).resetToView();
    setState(() => _selectedPoiId = null);
  }

  bool get _canWriteByPolicy {
    final session = ref.read(roomSessionProvider);
    return !session.isClientConnected ||
        session.editPolicy == EditPolicy.collaborative;
  }

  String _currentCenterCell() {
    try {
      final (px, py) = CoordConverter.latLngToPixel(_mapController.camera.center);
      return CoordConverter.pixelToCell(px, py);
    } catch (_) {
      return 'C3';
    }
  }

  void _zoomBy(double delta) {
    final cam = _mapController.camera;
    final nextZoom = (cam.zoom + delta)
        .clamp(MapConstants.minZoomDouble, MapConstants.maxZoom);
    _mapController.move(cam.center, nextZoom);
  }

  void _flyToPoi(PoiModel poi, {double targetZoom = 3.2}) {
    setState(() => _selectedPoiId = poi.id);
    DemirbogazMapView.animateToPixel(
      vsync: this,
      controller: _mapController,
      x: poi.x,
      y: poi.y,
      targetZoom: targetZoom,
    );
  }

  Future<void> _handleMapTap(double x, double y) async {
    final editor = ref.read(editModeControllerProvider);
    final editLocked = ref.read(editLockedProvider);

    if (editor.activeTool == EditorTool.ruler) {
      ref.read(editModeControllerProvider.notifier).pushRulerPoint(x, y);
      return;
    }

    if (editor.activeTool == EditorTool.addPin && !editLocked && _canWriteByPolicy) {
      await _openAddPinForm(x, y);
      ref.read(editModeControllerProvider.notifier).resetToView();
      return;
    }

    if (editor.activeTool == EditorTool.movePin &&
        editor.movingPoiId != null &&
        !editLocked &&
        _canWriteByPolicy) {
      final poi = ref.read(worldStateProvider).poisById[editor.movingPoiId!];
      if (poi != null) {
        await _movePoi(poi, x, y);
      }
      ref.read(editModeControllerProvider.notifier).resetToView();
      return;
    }

    if (_selectedPoiId != null) {
      setState(() => _selectedPoiId = null);
    }
  }

  Future<void> _handleMapLongPress(double x, double y) async {
    final editLocked = ref.read(editLockedProvider);
    if (!editLocked && _canWriteByPolicy) {
      await _openAddPinForm(x, y);
      return;
    }
    // Kilitliyken uzun basma: "Buraya Bak!" ping halkası gönder.
    ref.read(syncManagerProvider).sendPing(x, y);
  }

  Future<void> _openAddPinForm(double x, double y) async {
    final roleMode = ref.read(roleModeProvider);
    final result = await PoiFormSheet.show(
      context,
      x: x,
      y: y,
      roleMode: roleMode,
    );
    if (result == null) return;

    final clampedX = x.clamp(0.0, MapConstants.mapWidth);
    final clampedY = y.clamp(0.0, MapConstants.mapHeight);
    final cell = CoordConverter.pixelToCell(clampedX, clampedY);
    final world = ref.read(worldStateProvider);
    final tileNum = ref.read(mapRepositoryProvider).getNextTileNum(world, cell);
    final actorId = ref.read(actorIdProvider);

    final newPoi = PoiModel(
      id: IdGenerator.newPoiId(),
      tier: PoiTier.micro,
      name: result.name,
      shortType: result.shortType,
      category: result.category,
      iconKey: result.iconKey,
      x: clampedX,
      y: clampedY,
      cell: cell,
      tileNum: tileNum,
      visibility: result.visibility,
      isCustom: true,
      lootHint: result.lootHint,
      threat: result.threat,
      playerNote: result.playerNote,
      gmNote: result.gmNote,
    );

    final op = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.addPoi,
      targetId: newPoi.id,
      visibility: newPoi.visibility,
      after: newPoi.toJson(),
    );
    await ref.read(syncManagerProvider).proposeLocalOp(op);
    _showSnack('Yeni pin eklendi: ${newPoi.name} ($cell)');
  }

  Future<void> _openPoiDetail(PoiModel poi) async {
    setState(() => _selectedPoiId = poi.id);
    final roleMode = ref.read(roleModeProvider);
    final editLocked = ref.read(editLockedProvider);
    final settings = ref.read(appSettingsProvider);
    final canEditByPolicy = _canWriteByPolicy;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) => PoiDetailSheet(
        poi: poi,
        roleMode: roleMode,
        editLocked: editLocked,
        allowLootWhileLocked: settings.allowLootToggleWhileLocked,
        canEditByPolicy: canEditByPolicy,
        onPingHere: () {
          Navigator.of(sheetCtx).pop();
          ref.read(syncManagerProvider).sendPing(poi.x, poi.y);
        },
        onToggleLooted: () async {
          Navigator.of(sheetCtx).pop();
          await _toggleLooted(poi);
        },
        onToggleVisibility: () async {
          Navigator.of(sheetCtx).pop();
          await _toggleVisibility(poi);
        },
        onEdit: () async {
          Navigator.of(sheetCtx).pop();
          await _editPoi(poi);
        },
        onMove: () {
          Navigator.of(sheetCtx).pop();
          final ok = ref
              .read(editModeControllerProvider.notifier)
              .startMovePoi(poi.id, editLocked: editLocked);
          if (ok) {
            _showSnack('${poi.name} için haritada yeni konuma dokunun.');
          }
        },
        onDelete: () async {
          Navigator.of(sheetCtx).pop();
          await _deletePoi(poi);
        },
      ),
    );
  }

  Future<void> _toggleLooted(PoiModel poi) async {
    final actorId = ref.read(actorIdProvider);
    final nextVal = !poi.isLooted;
    final op = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.toggleLooted,
      targetId: poi.id,
      visibility: poi.visibility,
      before: {'isLooted': poi.isLooted},
      after: {'isLooted': nextVal},
    );
    await ref.read(syncManagerProvider).proposeLocalOp(op);
  }

  Future<void> _toggleVisibility(PoiModel poi) async {
    final actorId = ref.read(actorIdProvider);
    final nextVis = poi.visibility == VisibilityScope.player
        ? VisibilityScope.gmOnly
        : VisibilityScope.player;
    final op = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.updatePoi,
      targetId: poi.id,
      visibility: nextVis,
      before: {'visibility': poi.visibility.name},
      patch: {'visibility': nextVis.name},
      after: {'visibility': nextVis.name},
    );
    await ref.read(syncManagerProvider).proposeLocalOp(op);
    _showSnack(
      nextVis == VisibilityScope.player
          ? '${poi.name} oyunculara açıldı.'
          : '${poi.name} gizlendi.',
    );
  }

  Future<void> _editPoi(PoiModel poi) async {
    final roleMode = ref.read(roleModeProvider);
    final result = await PoiFormSheet.show(
      context,
      existing: poi,
      x: poi.x,
      y: poi.y,
      roleMode: roleMode,
    );
    if (result == null) return;

    final actorId = ref.read(actorIdProvider);
    final isGm = roleMode == RoleMode.gm;

    final patch = <String, dynamic>{
      'name': result.name,
      'shortType': result.shortType,
      'category': result.category,
      'iconKey': result.iconKey,
      'playerNote': result.playerNote,
      if (isGm) ...{
        'lootHint': result.lootHint,
        'threat': result.threat,
        'gmNote': result.gmNote,
        'visibility': result.visibility.name,
      },
    };
    final before = <String, dynamic>{
      'name': poi.name,
      'shortType': poi.shortType,
      'category': poi.category,
      'iconKey': poi.iconKey,
      'playerNote': poi.playerNote,
      if (isGm) ...{
        'lootHint': poi.lootHint,
        'threat': poi.threat,
        'gmNote': poi.gmNote,
        'visibility': poi.visibility.name,
      },
    };

    final op = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.updatePoi,
      targetId: poi.id,
      visibility: isGm ? result.visibility : poi.visibility,
      before: before,
      patch: patch,
      after: patch,
    );
    await ref.read(syncManagerProvider).proposeLocalOp(op);
    _showSnack('${result.name} güncellendi.');
  }

  Future<void> _movePoi(PoiModel poi, double newX, double newY) async {
    final session = ref.read(roomSessionProvider);
    final op = PoiDragHandler.buildMovePoiOp(
      poi: poi,
      newX: newX,
      newY: newY,
      actorId: ref.read(actorIdProvider),
      editLocked: ref.read(editLockedProvider),
      isClientConnected: session.isClientConnected,
      editPolicy: session.editPolicy,
    );
    if (op == null) return;
    await ref.read(syncManagerProvider).proposeLocalOp(op);
    _showSnack('${poi.name} taşındı (${op.after?['cell']}).');
  }

  Future<void> _deletePoi(PoiModel poi) async {
    final actorId = ref.read(actorIdProvider);
    final op = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.deletePoi,
      targetId: poi.id,
      visibility: poi.visibility,
      before: poi.toJson(),
      after: null,
    );
    await ref.read(syncManagerProvider).proposeLocalOp(op);
    setState(() => _selectedPoiId = null);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${poi.name} silindi.'),
        action: SnackBarAction(
          label: 'Geri Al',
          onPressed: () => unawaited(triggerUndo()),
        ),
      ),
    );
  }

  Future<void> _movePartyToken(double newX, double newY) async {
    final session = ref.read(roomSessionProvider);
    final current = ref.read(partyTokenProvider);
    final op = PoiDragHandler.buildMovePartyTokenOp(
      current: current,
      newX: newX,
      newY: newY,
      actorId: ref.read(actorIdProvider),
      editLocked: ref.read(editLockedProvider),
      isClientConnected: session.isClientConnected,
      editPolicy: session.editPolicy,
    );
    if (op == null) return;
    await ref.read(syncManagerProvider).proposeLocalOp(op);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final editLocked = settings.editLocked;
    final isBw = settings.theme == MapTheme.bw;
    final editor = ref.watch(editModeControllerProvider);
    final session = ref.watch(roomSessionProvider);
    final undoRedo = ref.watch(undoRedoControllerProvider);
    // WorldState değişimlerinde Undo/Redo düğme durumunu yenile.
    ref.watch(worldStateProvider);

    // Sunucudan OP_REJECT gelirse ince uyarı toast'ı göster.
    ref.listen(lastSyncErrorProvider, (prev, next) {
      if (next != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Senkronizasyon reddedildi: ${next.message}'),
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
        ref.read(lastSyncErrorProvider.notifier).clear();
      }
    });

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1) %90 Tam Ekran İnteraktif Harita
          DemirbogazMapView(
            mapController: _mapController,
            activeTool: editor.activeTool,
            selectedPoiId: _selectedPoiId,
            rulerStart: editor.rulerStart,
            rulerEnd: editor.rulerEnd,
            onPoiTap: _openPoiDetail,
            onMapTap: _handleMapTap,
            onMapLongPress: _handleMapLongPress,
            onPoiMoved: _movePoi,
            onPartyTokenMoved: _movePartyToken,
          ),

          // 2) Üst Yüzen Arama Çubuğu + Filtre Chip Şeridi + Koşullu Düzenleme Bandı
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: TopSearchBar(
                        isBw: isBw,
                        onSelectPoi: (poi) => _flyToPoi(poi),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CategoryFilterChips(isBw: isBw),
                  if (!editLocked) ...[
                    const SizedBox(height: 8),
                    EditModeBanner(
                      activeTool: editor.activeTool,
                      canUndo: undoRedo.canUndo,
                      canRedo: undoRedo.canRedo,
                      isBw: isBw,
                      onAddPinTap: () {
                        final ctrl =
                            ref.read(editModeControllerProvider.notifier);
                        if (editor.activeTool == EditorTool.addPin) {
                          ctrl.resetToView();
                        } else {
                          ctrl.selectTool(
                            EditorTool.addPin,
                            editLocked: editLocked,
                          );
                        }
                      },
                      onUndoTap: triggerUndo,
                      onRedoTap: triggerRedo,
                      onLockTap: () {
                        ref
                            .read(editModeControllerProvider.notifier)
                            .resetToView();
                        ref
                            .read(appSettingsProvider.notifier)
                            .setEditLocked(true);
                      },
                    ),
                  ],
                  if (editor.activeTool == EditorTool.ruler)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Material(
                        color: isBw ? Colors.black : const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          child: Text(
                            editor.rulerStart == null
                                ? 'Cetvel: Başlangıç noktasına dokunun'
                                : (editor.rulerEnd == null
                                    ? 'Cetvel: Bitiş noktasına dokunun'
                                    : 'Cetvel: Yeniden ölçmek için dokunun'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // 3) Sağ Kenar Kompakt Kontrol Düğmeleri
          SafeArea(
            child: Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 12, 18),
                child: FloatingMapControls(
                  isBw: isBw,
                  isRulerActive: editor.activeTool == EditorTool.ruler,
                  isRoomActive: session.isActive,
                  connectedPeerCount: session.connectedPeers.length,
                  onZoomIn: () => _zoomBy(0.5),
                  onZoomOut: () => _zoomBy(-0.5),
                  onResetCity: () => DemirbogazMapView.resetCameraToCity(
                    vsync: this,
                    controller: _mapController,
                  ),
                  onToggleRuler: () =>
                      ref.read(editModeControllerProvider.notifier).toggleRuler(),
                  onToggleTheme: () =>
                      ref.read(appSettingsProvider.notifier).toggleTheme(),
                  onOpenSync: () => SyncRoomModal.show(context),
                  onOpenSettings: () => SettingsSheet.show(
                    context,
                    currentCenterCell: _currentCenterCell(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
