import 'dart:convert';
import 'dart:typed_data';

import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/filter_state.dart';
import 'package:demirbogaz_app/domain/models/metro_model.dart';
import 'package:demirbogaz_app/domain/models/park_model.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/export/map_pdf_exporter.dart';
import 'package:flutter_test/flutter_test.dart';

/// 1×1 şeffaf PNG (test ortamında gerçek WebP codec olmadan hızlı PDF testi).
final Uint8List _dummyPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89,
  0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54,
  0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01,
  0x0D, 0x0A, 0x2D, 0xB4,
  0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44,
  0xAE, 0x42, 0x60, 0x82,
]);

Future<Uint8List> _fakeRegionBuilder({
  required MapTheme theme,
  required double srcLeft,
  required double srcTop,
  required double srcWidth,
  required double srcHeight,
  required int targetZoom,
}) async =>
    _dummyPng;

int _countPdfPages(Uint8List bytes) {
  final text = latin1.decode(bytes, allowInvalid: true);
  return RegExp(r'/Type\s*/Page\b(?!s)').allMatches(text).length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  WorldState buildTestWorld() {
    return WorldState.fromBasePois(const [
      PoiModel(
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
        colorRgb: [46, 111, 184],
      ),
      PoiModel(
        id: 'custom_1',
        tier: PoiTier.micro,
        name: 'Yeni Sığınak',
        shortType: 'Sığınak',
        category: 'shelter',
        iconKey: 'shield',
        x: 4500,
        y: 3000,
        cell: 'C3',
        visibility: VisibilityScope.player,
        isCustom: true,
      ),
      PoiModel(
        id: 'looted_1',
        tier: PoiTier.major,
        name: 'Kuzey Devlet Hast.',
        shortType: 'Sağlık',
        category: 'health',
        iconKey: 'cross',
        x: 5743,
        y: 1329,
        cell: 'B4',
        visibility: VisibilityScope.player,
        isLooted: true,
      ),
    ]).copyWith(
      partyToken: const PartyTokenModel(
        x: 4600,
        y: 3100,
        cell: 'C3',
        label: 'Ekip',
      ),
    );
  }

  const lines = [
    MetroLineModel(
      id: 'M1',
      name: 'M1 Batı–Doğu',
      colorHex: 0xFFD93025,
      points: [(1200, 4414), (4189, 3514), (7671, 3129)],
      segments: [],
      isLoop: false,
    ),
  ];

  const stations = [
    MetroStationModel(
      name: 'Yarımada Merkez',
      lines: ['M1', 'M2'],
      isHub: true,
      x: 4189,
      y: 3514,
      cell: 'C3',
    ),
  ];

  const parks = [
    AgriculturalParkModel(name: 'Merkez Korusu', x: 5679, y: 3129, cell: 'C4'),
  ];

  const geoLabels = [
    GeoLabelModel(
      name: 'DEMİRBOĞAZ',
      kind: 'strait',
      x: 4800,
      y: 2400,
      angle: -74,
      sizeTier: 1,
    ),
  ];

  test('exports valid 1-page singleFullMap PDF with live POIs', () async {
    final bytes = await MapPdfExporter.export(
      worldState: buildTestWorld(),
      metroLines: lines,
      metroStations: stations,
      agParks: parks,
      geoLabels: geoLabels,
      roleMode: RoleMode.player,
      theme: MapTheme.color,
      filterState: const FilterState(),
      options: const PdfExportOptions(
        format: PdfExportFormat.singleFullMap,
        opChangeCount: 3,
      ),
      regionImageBuilder: _fakeRegionBuilder,
    );

    expect(bytes.length, greaterThan(1000));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(_countPdfPages(bytes), 1);
  });

  test('exports exact 25-page grid5x5A4 PDF (and 26 pages with cover)', () async {
    final bytes25 = await MapPdfExporter.export(
      worldState: buildTestWorld(),
      metroLines: lines,
      metroStations: stations,
      agParks: parks,
      geoLabels: geoLabels,
      roleMode: RoleMode.gm,
      theme: MapTheme.bw,
      filterState: const FilterState(),
      options: const PdfExportOptions(
        format: PdfExportFormat.grid5x5A4,
        includeOverviewCover: false,
        seamlessPosterMode: true,
        opChangeCount: 3,
      ),
      regionImageBuilder: _fakeRegionBuilder,
    );

    expect(ascii.decode(bytes25.sublist(0, 5)), '%PDF-');
    expect(_countPdfPages(bytes25), 25);

    final bytes26 = await MapPdfExporter.export(
      worldState: buildTestWorld(),
      metroLines: lines,
      metroStations: stations,
      agParks: parks,
      geoLabels: geoLabels,
      roleMode: RoleMode.player,
      theme: MapTheme.color,
      filterState: const FilterState(),
      options: const PdfExportOptions(
        format: PdfExportFormat.grid5x5A4,
        includeOverviewCover: true,
        opChangeCount: 3,
      ),
      regionImageBuilder: _fakeRegionBuilder,
    );

    expect(ascii.decode(bytes26.sublist(0, 5)), '%PDF-');
    expect(_countPdfPages(bytes26), 26);
  });
}
