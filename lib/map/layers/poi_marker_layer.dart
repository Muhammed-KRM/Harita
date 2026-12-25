import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/editor/poi_drag_handler.dart';
import 'package:demirbogaz_app/map/painters/poi_badge_painter.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// `visiblePoisProvider` (viewport + `%15` tampon + `overrideLOD`) üzerinden
/// POI rozetlerini çizen ve tıklama/sürükleme olaylarını ileten katman.
class PoiMarkerLayer extends ConsumerWidget {
  final bool isBw;
  final bool canDrag;
  final String? selectedPoiId;
  final ValueChanged<PoiModel> onPoiTap;
  final void Function(PoiModel poi, double newX, double newY)? onPoiMoved;

  const PoiMarkerLayer({
    super.key,
    required this.isBw,
    required this.canDrag,
    this.selectedPoiId,
    required this.onPoiTap,
    this.onPoiMoved,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final camera = MapCamera.of(context);
    final query = ViewportQuery.fromBounds(camera.visibleBounds, camera.zoom);
    final pois = ref.watch(visiblePoisProvider(query));
    final filter = ref.watch(filterStateProvider);
    final isFiltering = filter.isFiltering;

    final markers = <Marker>[
      for (final poi in pois)
        Marker(
          key: ValueKey('poi_${poi.id}'),
          point: CoordConverter.pixelToLatLng(poi.x, poi.y),
          width: _markerBoxWidth(poi, camera.zoom, isFiltering),
          height: _markerBoxHeight(poi, camera.zoom, isFiltering),
          alignment: Alignment.center,
          child: _InteractivePoiMarker(
            poi: poi,
            camera: camera,
            isBw: isBw,
            canDrag: canDrag,
            isHighlighted: isFiltering || poi.id == selectedPoiId,
            showLabel: _shouldShowLabel(poi, camera.zoom, isFiltering),
            onTap: () => onPoiTap(poi),
            onMoved: onPoiMoved == null
                ? null
                : (newX, newY) => onPoiMoved!(poi, newX, newY),
          ),
        ),
    ];

    return MarkerLayer(markers: markers);
  }

  bool _shouldShowLabel(PoiModel poi, double zoom, bool isFiltering) {
    if (isFiltering) return true;
    if (poi.tier == PoiTier.faction) return true;
    if (poi.tier == PoiTier.major && zoom >= 2.0) return true;
    if (poi.tier == PoiTier.remote && zoom >= 2.1) return true;
    return zoom >= 3.35;
  }

  double _markerBoxWidth(PoiModel poi, double zoom, bool isFiltering) {
    return _shouldShowLabel(poi, zoom, isFiltering) ? 148.0 : 48.0;
  }

  double _markerBoxHeight(PoiModel poi, double zoom, bool isFiltering) {
    return _shouldShowLabel(poi, zoom, isFiltering) ? 62.0 : 48.0;
  }
}

class _InteractivePoiMarker extends StatefulWidget {
  final PoiModel poi;
  final MapCamera camera;
  final bool isBw;
  final bool canDrag;
  final bool isHighlighted;
  final bool showLabel;
  final VoidCallback onTap;
  final void Function(double newX, double newY)? onMoved;

  const _InteractivePoiMarker({
    required this.poi,
    required this.camera,
    required this.isBw,
    required this.canDrag,
    required this.isHighlighted,
    required this.showLabel,
    required this.onTap,
    this.onMoved,
  });

  @override
  State<_InteractivePoiMarker> createState() => _InteractivePoiMarkerState();
}

class _InteractivePoiMarkerState extends State<_InteractivePoiMarker> {
  Offset _dragDelta = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final badge = PoiBadgeWidget(
      poi: widget.poi,
      isBw: widget.isBw,
      isHighlighted: widget.isHighlighted,
      showLabel: widget.showLabel,
    );

    if (!widget.canDrag || widget.onMoved == null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Center(child: badge),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPressStart: (_) => setState(() => _dragDelta = Offset.zero),
      onLongPressMoveUpdate: (details) {
        setState(() => _dragDelta = details.offsetFromOrigin);
      },
      onLongPressEnd: (_) {
        final delta = _dragDelta;
        setState(() => _dragDelta = Offset.zero);
        if (delta.distance < 3) return;
        final (newX, newY) = PoiDragHandler.applyScreenDelta(
          camera: widget.camera,
          originX: widget.poi.x,
          originY: widget.poi.y,
          screenDelta: delta,
        );
        widget.onMoved!(newX, newY);
      },
      child: Transform.translate(
        offset: _dragDelta,
        child: Center(child: badge),
      ),
    );
  }
}
