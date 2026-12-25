import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/filter_state.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/rules/lod_filter_engine.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PoiModel makePoi({
    required String id,
    required PoiTier tier,
    required String name,
    String shortType = '',
    String category = 'health',
    double x = 4500,
    double y = 3000,
    VisibilityScope visibility = VisibilityScope.player,
    bool isLooted = false,
  }) {
    return PoiModel(
      id: id,
      tier: tier,
      name: name,
      shortType: shortType,
      category: category,
      iconKey: 'cross',
      x: x,
      y: y,
      cell: CoordConverter.pixelToCell(x, y),
      visibility: visibility,
      isLooted: isLooted,
    );
  }

  group('CoordConverter', () {
    test('normalizeTr folds Turkish letters accurately', () {
      expect(CoordConverter.normalizeTr('Güneş Eczanesi'), 'gunes eczanesi');
      expect(CoordConverter.normalizeTr('İSTANBUL IŞIK ÇÖLÜ'), 'istanbul isik colu');
      expect(CoordConverter.normalizeTr('ŞİŞLİ ÖĞRETMEN'), 'sisli ogretmen');
    });

    test('pixelToLatLng and latLngToPixel round-trip with 0 drift', () {
      for (final (x, y) in [(0.0, 0.0), (4500.0, 3000.0), (9000.0, 6000.0)]) {
        final ll = CoordConverter.pixelToLatLng(x, y);
        final back = CoordConverter.latLngToPixel(ll);
        expect(back.$1, closeTo(x, 1e-9));
        expect(back.$2, closeTo(y, 1e-9));
      }
    });

    test('pixelToLatLng aligns exactly with flutter_map CrsSimple at z=0,3,5', () {
      const crs = CrsSimple();
      for (final (z, divisor) in [(0.0, 32.0), (3.0, 4.0), (5.0, 1.0)]) {
        for (final (x, y) in [
          (0.0, 0.0),
          (4500.0, 3000.0),
          (9000.0, 6000.0),
          (9216.0, 6144.0),
        ]) {
          final offset = crs.latLngToOffset(CoordConverter.pixelToLatLng(x, y), z);
          expect(offset.dx, closeTo(x / divisor, 1e-6));
          expect(offset.dy, closeTo(y / divisor, 1e-6));
        }
      }
      // Verify LatLngBounds never asserts on mapBounds or tileCanvasBounds
      expect(CoordConverter.mapBounds.isOverlapping(CoordConverter.tileCanvasBounds), isTrue);
    });

    test('pixelToCell maps corners and center to A1..E5', () {
      expect(CoordConverter.pixelToCell(0, 0), 'A1');
      expect(CoordConverter.pixelToCell(4500, 3000), 'C3');
      expect(CoordConverter.pixelToCell(9000, 6000), 'E5');
    });
  });

  group('LodFilterEngine', () {
    final pois = [
      makePoi(
        id: 'fac_01',
        tier: PoiTier.faction,
        name: 'Lonca Meydanı',
        category: 'faction',
        shortType: 'Çete Üssü',
      ),
      makePoi(
        id: 'maj_01',
        tier: PoiTier.major,
        name: 'Devlet Hastanesi',
        category: 'health',
        shortType: 'Sağlık',
      ),
      makePoi(
        id: 'mic_01',
        tier: PoiTier.micro,
        name: 'Güneş Eczanesi',
        category: 'health',
        shortType: 'Eczane',
        visibility: VisibilityScope.gmOnly,
      ),
      makePoi(
        id: 'mic_02',
        tier: PoiTier.micro,
        name: 'Merkez Eczanesi',
        category: 'health',
        shortType: 'Eczane',
        visibility: VisibilityScope.player,
        isLooted: true,
      ),
      makePoi(
        id: 'mic_03',
        tier: PoiTier.micro,
        name: 'Usta Nalbur',
        category: 'hardware',
        shortType: 'Nalbur',
        visibility: VisibilityScope.gmOnly,
      ),
    ];

    final fullMap = CoordConverter.mapBounds;

    test('normal zoom LOD reveals faction -> major -> micro progressively', () {
      const noFilter = FilterState();

      final low = LodFilterEngine.computeVisiblePois(
        allPois: pois,
        filter: noFilter,
        currentZoom: 1.0,
        roleMode: RoleMode.gm,
        viewport: fullMap,
      );
      expect(low.map((p) => p.id), ['fac_01']);

      final mid = LodFilterEngine.computeVisiblePois(
        allPois: pois,
        filter: noFilter,
        currentZoom: 2.0,
        roleMode: RoleMode.gm,
        viewport: fullMap,
      );
      expect(mid.map((p) => p.id).toSet(), {'fac_01', 'maj_01'});

      final highGm = LodFilterEngine.computeVisiblePois(
        allPois: pois,
        filter: noFilter,
        currentZoom: 3.5,
        roleMode: RoleMode.gm,
        viewport: fullMap,
      );
      expect(highGm.length, 5);

      final highPlayer = LodFilterEngine.computeVisiblePois(
        allPois: pois,
        filter: noFilter,
        currentZoom: 3.5,
        roleMode: RoleMode.player,
        viewport: fullMap,
      );
      expect(highPlayer.map((p) => p.id).toSet(), {'fac_01', 'maj_01', 'mic_02'});
    });

    test('filter override shows matching micro POIs even at zoom 0.5', () {
      const filter = FilterState(activeFilterKeys: {'eczane'});
      final visible = LodFilterEngine.computeVisiblePois(
        allPois: pois,
        filter: filter,
        currentZoom: 0.5,
        roleMode: RoleMode.gm,
        viewport: fullMap,
      );
      expect(visible.map((p) => p.id).toSet(), {'mic_01', 'mic_02'});
      expect(LodFilterEngine.countMatchesByKey(pois, 'eczane', RoleMode.gm), 2);
      expect(LodFilterEngine.countMatchesByKey(pois, 'eczane', RoleMode.player), 1);
    });

    test('Turkish diacritic-folded search overrides LOD and respects hideLooted', () {
      const filter = FilterState(searchQuery: 'gunes ecz');
      final found = LodFilterEngine.computeVisiblePois(
        allPois: pois,
        filter: filter,
        currentZoom: 0.5,
        roleMode: RoleMode.gm,
        viewport: fullMap,
      );
      expect(found.map((p) => p.id), ['mic_01']);

      const hideLooted = FilterState(
        activeFilterKeys: {'eczane'},
        hideLooted: true,
      );
      final unlooted = LodFilterEngine.computeVisiblePois(
        allPois: pois,
        filter: hideLooted,
        currentZoom: 0.5,
        roleMode: RoleMode.gm,
        viewport: fullMap,
      );
      expect(unlooted.map((p) => p.id), ['mic_01']);
    });

    test('viewport culling uses 15% padding ratio', () {
      final box = LatLngBounds(
        CoordConverter.pixelToLatLng(2000, 3000),
        CoordConverter.pixelToLatLng(3000, 2000),
      );
      // Width = 1000 px -> 15% pad = 150 px on each side -> x=3120 inside, x=3200 outside
      final edgeInside = makePoi(
        id: 'inside',
        tier: PoiTier.faction,
        name: 'İçeride',
        x: 3120,
        y: 2500,
      );
      final edgeOutside = makePoi(
        id: 'outside',
        tier: PoiTier.faction,
        name: 'Dışarıda',
        x: 3200,
        y: 2500,
      );

      final result = LodFilterEngine.computeVisiblePois(
        allPois: [edgeInside, edgeOutside],
        filter: const FilterState(),
        currentZoom: 1.0,
        roleMode: RoleMode.player,
        viewport: box,
      );
      expect(result.map((p) => p.id), ['inside']);
    });
  });
}
