import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/map/bounded_asset_tile_provider.dart';
import 'package:demirbogaz_app/map/layers/faction_influence_layer.dart';
import 'package:demirbogaz_app/map/layers/grid_5x5_layer.dart';
import 'package:demirbogaz_app/map/layers/metro_vector_layer.dart';
import 'package:demirbogaz_app/map/layers/park_label_layer.dart';
import 'package:demirbogaz_app/map/layers/poi_marker_layer.dart';
import 'package:demirbogaz_app/map/layers/ruler_overlay_layer.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:demirbogaz_app/state/sync_providers.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Demirboğaz v2 ana `flutter_map` (`CrsSimple`) görüntüleme bileşeni.
///
/// Katman sırası:
/// 1. Çevrimdışı WebP karo tabanı (`BoundedAssetTileProvider`, Renkli / S-B)
/// 2. `FactionInfluenceLayer` (yalnızca GM Modu + ayar açıksa)
/// 3. `Grid5x5Layer` (`A1..E5` 1800×1200 baskı atlası ızgarası)
/// 4. `MetroVectorLayer` (`M1..M5` renkli / kartografik S-B + 30 istasyon)
/// 5. `ParkLabelLayer` (8 tarım parkı + 19 coğrafi etiket)
/// 6. `PoiMarkerLayer` (`visiblePoisProvider` + `%15` tampon + `overrideLOD`)
/// 7. `RulerOverlayLayer` (cetvel + 4 sn `PING_MARKER` + sürüklenebilir `PartyToken`)
class DemirbogazMapView extends ConsumerStatefulWidget {
  final MapController mapController;
  final EditorTool activeTool;
  final String? selectedPoiId;
  final (double x, double y)? rulerStart;
  final (double x, double y)? rulerEnd;
  final ValueChanged<PoiModel> onPoiTap;
  final void Function(double x, double y) onMapTap;
  final void Function(double x, double y) onMapLongPress;
  final void Function(PoiModel poi, double newX, double newY) onPoiMoved;
  final void Function(double newX, double newY) onPartyTokenMoved;

  const DemirbogazMapView({
    super.key,
    required this.mapController,
    required this.activeTool,
    this.selectedPoiId,
    this.rulerStart,
    this.rulerEnd,
    required this.onPoiTap,
    required this.onMapTap,
    required this.onMapLongPress,
    required this.onPoiMoved,
    required this.onPartyTokenMoved,
  });

  /// Kamerayı yumuşak animasyonla verilen `(x, y)` piksel noktasına taşır.
  static void animateToPixel({
    required TickerProvider vsync,
    required MapController controller,
    required double x,
    required double y,
    double? targetZoom,
    Duration duration = const Duration(milliseconds: 420),
  }) {
    final dest = CoordConverter.pixelToLatLng(x, y);
    final startCenter = controller.camera.center;
    final startZoom = controller.camera.zoom;
    final endZoom = (targetZoom ?? startZoom).clamp(
      MapConstants.minZoomDouble,
      MapConstants.maxZoom,
    );

    final animController = AnimationController(vsync: vsync, duration: duration);
    final curve = CurvedAnimation(
      parent: animController,
      curve: Curves.easeOutCubic,
    );
    final latTween = Tween<double>(begin: startCenter.latitude, end: dest.latitude);
    final lngTween = Tween<double>(begin: startCenter.longitude, end: dest.longitude);
    final zoomTween = Tween<double>(begin: startZoom, end: endZoom);

    animController.addListener(() {
      controller.move(
        LatLng(latTween.evaluate(curve), lngTween.evaluate(curve)),
        zoomTween.evaluate(curve),
      );
    });
    animController.addStatusListener((status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        curve.dispose();
        animController.dispose();
      }
    });
    animController.forward();
  }

  /// Tüm şehri ekrana sığdıran başlangıç görünümüne yumuşak dönüş.
  static void resetCameraToCity({
    required TickerProvider vsync,
    required MapController controller,
  }) {
    animateToPixel(
      vsync: vsync,
      controller: controller,
      x: MapConstants.mapWidth / 2,
      y: MapConstants.mapHeight / 2,
      targetZoom: MapConstants.defaultInitialZoom,
    );
  }

  @override
  ConsumerState<DemirbogazMapView> createState() => _DemirbogazMapViewState();
}

class _DemirbogazMapViewState extends ConsumerState<DemirbogazMapView> {
  final BoundedAssetTileProvider _colorTileProvider = BoundedAssetTileProvider();
  final BoundedAssetTileProvider _bwTileProvider = BoundedAssetTileProvider();

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final filter = ref.watch(filterStateProvider);
    final roleMode = ref.watch(roleModeProvider);
    final editLocked = ref.watch(editLockedProvider);
    final session = ref.watch(roomSessionProvider);
    final world = ref.watch(worldStateProvider);
    final metroLines = ref.watch(metroLinesProvider);
    final metroStations = ref.watch(metroStationsProvider);
    final agParks = ref.watch(agParksProvider);
    final geoLabels = ref.watch(geoLabelsProvider);
    final pings = ref.watch(pingMarkersProvider);

    final isBw = settings.theme == MapTheme.bw;
    final canEditByPolicy = !session.isClientConnected ||
        session.editPolicy == EditPolicy.collaborative;
    final canDragPoi = !editLocked && canEditByPolicy;
    final canMovePartyToken = !editLocked && canEditByPolicy;

    final tileTemplate = isBw
        ? 'assets/tiles/bw/{z}_{x}_{y}.webp'
        : 'assets/tiles/color/{z}_{x}_{y}.webp';

    return ColoredBox(
      color: isBw ? const Color(0xFFFFFFFF) : const Color(0xFFDFEDF5),
      child: FlutterMap(
        mapController: widget.mapController,
        options: MapOptions(
          crs: const CrsSimple(),
          backgroundColor: isBw ? const Color(0xFFFFFFFF) : const Color(0xFFDFEDF5),
          initialCenter: CoordConverter.pixelToLatLng(
            MapConstants.mapWidth / 2,
            MapConstants.mapHeight / 2,
          ),
          initialZoom: MapConstants.defaultInitialZoom,
          minZoom: MapConstants.minZoomDouble,
          maxZoom: MapConstants.maxZoom,
          cameraConstraint: CameraConstraint.containCenter(
            bounds: CoordConverter.mapBounds,
          ),
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
          onTap: (tapPosition, latLng) {
            final (px, py) = CoordConverter.latLngToPixel(latLng);
            widget.onMapTap(px, py);
          },
          onLongPress: (tapPosition, latLng) {
            final (px, py) = CoordConverter.latLngToPixel(latLng);
            widget.onMapLongPress(px, py);
          },
        ),
        children: [
          _MapBoundsClipLayer(
            child: TileLayer(
              key: ValueKey('tile_${isBw ? 'bw' : 'color'}'),
              urlTemplate: tileTemplate,
              tileDimension: MapConstants.tileSize,
              minZoom: double.negativeInfinity,
              maxZoom: double.infinity,
              minNativeZoom: MapConstants.minZoom,
              maxNativeZoom: MapConstants.maxNativeZoom,
              tileProvider: isBw ? _bwTileProvider : _colorTileProvider,
              evictErrorTileStrategy: EvictErrorTileStrategy.none,
            ),
          ),
          if (roleMode == RoleMode.gm && filter.showFactionHalos)
            FactionInfluenceLayer(
              allPois: world.allPois,
              isBw: isBw,
            ),
          if (filter.showGrid5x5)
            Grid5x5Layer(isBw: isBw),
          if (filter.showMetro)
            MetroVectorLayer(
              lines: metroLines,
              stations: metroStations,
              isBw: isBw,
            ),
          ParkLabelLayer(
            parks: agParks,
            geoLabels: geoLabels,
            isBw: isBw,
          ),
          PoiMarkerLayer(
            isBw: isBw,
            canDrag: canDragPoi,
            selectedPoiId: widget.selectedPoiId,
            onPoiTap: widget.onPoiTap,
            onPoiMoved: widget.onPoiMoved,
          ),
          RulerOverlayLayer(
            rulerStart: widget.rulerStart,
            rulerEnd: widget.rulerEnd,
            pings: pings,
            partyToken: world.partyToken,
            showPartyToken: filter.showPartyToken,
            canMovePartyToken: canMovePartyToken,
            isBw: isBw,
            onPartyTokenMoved: widget.onPartyTokenMoved,
          ),
        ],
      ),
    );
  }
}

/// Aktif harita tuvalini (`0..9000 × 0..6000` px) kırpar; sanal karo tuvalinin
/// sağ/altındaki `BORDER_REPLICATE` uzama şeritlerini gizler.
class _MapBoundsClipLayer extends StatelessWidget {
  final Widget child;

  const _MapBoundsClipLayer({required this.child});

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final topLeft =
        camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(0, 0));
    final bottomRight = camera.latLngToScreenOffset(
      CoordConverter.pixelToLatLng(
        MapConstants.mapWidth,
        MapConstants.mapHeight,
      ),
    );
    return ClipRect(
      clipper: _RectClipper(Rect.fromPoints(topLeft, bottomRight)),
      child: child,
    );
  }
}

class _RectClipper extends CustomClipper<Rect> {
  final Rect rect;

  const _RectClipper(this.rect);

  @override
  Rect getClip(Size size) => rect;

  @override
  bool shouldReclip(covariant _RectClipper oldClipper) =>
      oldClipper.rect != rect;
}
