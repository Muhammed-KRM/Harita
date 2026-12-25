import 'dart:io';

import 'package:demirbogaz_app/app.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/app_settings.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:demirbogaz_app/ui/widgets/gm_password_dialog.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

PoiModel _samplePharmacy({
  String id = 'micro_ecz_1',
  String name = 'Güneş Eczanesi',
  double x = 4500,
  double y = 3000,
  VisibilityScope visibility = VisibilityScope.player,
}) {
  return PoiModel(
    id: id,
    tier: PoiTier.micro,
    name: name,
    shortType: 'Eczane',
    category: 'health',
    iconKey: 'cross',
    x: x,
    y: y,
    cell: CoordConverter.pixelToCell(x, y),
    visibility: visibility,
  );
}

PoiModel _sampleFaction() {
  return const PoiModel(
    id: 'fac_01',
    tier: PoiTier.faction,
    name: 'Lonca Meydanı',
    shortType: 'Çete Üssü',
    category: 'faction',
    iconKey: 'shield',
    x: 2871,
    y: 1329,
    cell: 'B2',
    visibility: VisibilityScope.player,
    factionNumber: 1,
    influenceRadius: 900,
  );
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  List<PoiModel>? pois,
  AppSettings settings = const AppSettings(),
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final world = WorldState.fromBasePois(pois ?? [_sampleFaction(), _samplePharmacy()]);
  final baseData = BaseMapData(
    pois: pois ?? [_sampleFaction(), _samplePharmacy()],
    metroLines: const [],
    metroStations: const [],
    agParks: const [],
    geoLabels: const [],
    width: MapConstants.mapWidth,
    height: MapConstants.mapHeight,
    metersPerPx: MapConstants.metersPerPx,
  );

  final tempDir = Directory.systemTemp.createTempSync('demirbogaz_widget_test_');
  addTearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      actorIdProvider.overrideWithValue('test_actor'),
      initialAppSettingsProvider.overrideWithValue(settings),
      initialWorldStateProvider.overrideWithValue(world),
      baseMapDataProvider.overrideWith((ref) async => baseData),
      localStorageServiceProvider.overrideWithValue(
        LocalStorageService(baseDirectory: tempDir),
      ),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const DemirbogazApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
  return container;
}

void main() {
  testWidgets('1. Uygulama Oyuncu modunda ve düzenleme kilitli açılır',
      (tester) async {
    final container = await _pumpApp(tester);

    expect(container.read(roleModeProvider), RoleMode.player);
    expect(container.read(editLockedProvider), isTrue);
    expect(find.byKey(const ValueKey('edit_mode_banner')), findsNothing);
    expect(find.byKey(const ValueKey('chip_tumu')), findsOneWidget);
    expect(find.byKey(const ValueKey('chip_eczane')), findsOneWidget);
  });

  test('2. CoordConverter CrsSimple köşe hizalama testi (z=0, z=3, z=5)', () {
    const crs = CrsSimple();
    const corners = [
      (0.0, 0.0),
      (MapConstants.mapWidth, MapConstants.mapHeight),
    ];

    for (final z in [0.0, 3.0, 5.0]) {
      final expectedScaleRatio = crs.scale(z) / crs.scale(5.0);
      for (final (px, py) in corners) {
        final ll = CoordConverter.pixelToLatLng(px, py);
        final projected = crs.latLngToOffset(ll, z);
        final origin = crs.latLngToOffset(CoordConverter.pixelToLatLng(0, 0), z);
        final dx = projected.dx - origin.dx;
        final dy = projected.dy - origin.dy;

        expect(dx, closeTo(px * expectedScaleRatio, 1e-6));
        expect(dy, closeTo(py * expectedScaleRatio, 1e-6));

        final (backX, backY) = CoordConverter.latLngToPixel(ll);
        expect(backX, closeTo(px, 1e-6));
        expect(backY, closeTo(py, 1e-6));
      }
    }
  });

  testWidgets('3. GmPasswordDialog yanlış şifreyi reddeder, Zombi ile GM açar',
      (tester) async {
    final container = await _pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('btn_open_settings')));
    await tester.pumpAndSettle();

    // Oyuncu modundayken 'Bu cihazda GM oturumunu hatırla' GİZLİ olmalıdır.
    expect(find.text('Bu cihazda GM oturumunu hatırla'), findsNothing);
    expect(find.byKey(const ValueKey('switch_remember_gm')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('switch_gm_mode')));
    await tester.pumpAndSettle();

    expect(find.byType(GmPasswordDialog), findsOneWidget);

    // Yanlış şifre
    await tester.enterText(
      find.byKey(const ValueKey('gm_password_field')),
      'zombi', // büyük/küçük harf duyarlı
    );
    await tester.tap(find.byKey(const ValueKey('gm_password_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Hatalı şifre! Lütfen tekrar deneyin.'), findsOneWidget);
    expect(container.read(roleModeProvider), RoleMode.player);
    expect(find.byKey(const ValueKey('switch_remember_gm')), findsNothing);

    // Doğru şifre: Zombi
    await tester.enterText(
      find.byKey(const ValueKey('gm_password_field')),
      'Zombi',
    );
    await tester.tap(find.byKey(const ValueKey('gm_password_submit')));
    await tester.pumpAndSettle();

    expect(find.byType(GmPasswordDialog), findsNothing);
    expect(container.read(roleModeProvider), RoleMode.gm);

    // GM moduna geçildikten sonra 'Bu cihazda GM oturumunu hatırla' GÖRÜNÜR olmalıdır.
    expect(find.text('Bu cihazda GM oturumunu hatırla'), findsOneWidget);
    expect(find.byKey(const ValueKey('switch_remember_gm')), findsOneWidget);
  });

  testWidgets('4. Eczane filtresi düşük zoomda (z=1.0) mikro eczaneyi gösterir',
      (tester) async {
    final pharmacy = _samplePharmacy(id: 'micro_ecz_99', name: 'Şifa Eczanesi');
    final container = await _pumpApp(
      tester,
      pois: [_sampleFaction(), pharmacy],
    );

    final lowZoomQuery = ViewportQuery.fullMap(zoom: 1.0);
    // Filtre yokken mikro-POI z=1.0'da gizlidir.
    expect(
      container.read(visiblePoisProvider(lowZoomQuery)).map((p) => p.id),
      isNot(contains('micro_ecz_99')),
    );

    // Eczane chip'ine dokununca overrideLOD devreye girer ve eczane görünür.
    await tester.tap(find.byKey(const ValueKey('chip_eczane')));
    await tester.pump();

    expect(container.read(filterStateProvider).activeFilterKeys, contains('eczane'));
    expect(
      container.read(visiblePoisProvider(lowZoomQuery)).map((p) => p.id),
      contains('micro_ecz_99'),
    );
  });

  testWidgets('5. Edit Lock açıldığında banner görünür ve Undo/Redo çalışır',
      (tester) async {
    final container = await _pumpApp(tester);

    // Ayarlar'dan düzenleme kilidini aç (şifresiz).
    await tester.tap(find.byKey(const ValueKey('btn_open_settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('switch_edit_lock')));
    await tester.pumpAndSettle();

    // Sheet'i kapat.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(container.read(editLockedProvider), isFalse);
    expect(find.byKey(const ValueKey('edit_mode_banner')), findsOneWidget);

    // Bir POI ekleyip banner'daki Undo/Redo ile geri al & yeniden uygula.
    final added = _samplePharmacy(id: 'custom_test_1', name: 'Yeni Eczane');
    final addOp = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: 'test_actor',
      type: MapOpType.addPoi,
      targetId: added.id,
      visibility: VisibilityScope.player,
      after: added.toJson(),
    );
    await tester.runAsync(
      () => container.read(undoRedoControllerProvider).pushAndExecute(addOp),
    );
    await tester.pump();

    expect(
      container.read(worldStateProvider).poisById['custom_test_1']?.isDeleted,
      isFalse,
    );

    // Undo butonuna bas.
    await tester.tap(find.byKey(const ValueKey('banner_undo_btn')));
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      container.read(worldStateProvider).poisById['custom_test_1']?.isDeleted,
      isTrue,
    );

    // Redo butonuna bas.
    await tester.tap(find.byKey(const ValueKey('banner_redo_btn')));
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      container.read(worldStateProvider).poisById['custom_test_1']?.isDeleted,
      isFalse,
    );
  });
}
