import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:demirbogaz_app/core/constants/category_registry.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/filter_state.dart';
import 'package:demirbogaz_app/domain/models/metro_model.dart';
import 'package:demirbogaz_app/domain/models/park_model.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// PDF dışa aktarım formatı.
enum PdfExportFormat {
  /// Tek büyük yatay sayfada tüm şehir haritası.
  singleFullMap,

  /// 5×5 = 25 adet A4 yatay parçaya bölünmüş harita (`A1..E5`).
  grid5x5A4,
}

/// PDF üretim seçenekleri.
class PdfExportOptions {
  final PdfExportFormat format;
  final bool includeOverviewCover;
  final bool seamlessPosterMode;
  final bool includeMicroPois;
  final int opChangeCount;
  final bool highResTiles;

  const PdfExportOptions({
    required this.format,
    this.includeOverviewCover = false,
    this.seamlessPosterMode = false,
    this.includeMicroPois = true,
    this.opChangeCount = 0,
    this.highResTiles = false,
  });

  int get totalMapPages => switch (format) {
        PdfExportFormat.singleFullMap => 1,
        PdfExportFormat.grid5x5A4 => 25 + (includeOverviewCover ? 1 : 0),
      };
}

/// İlerleme bildirimi (`done`, `total`, `label`).
typedef PdfProgressCallback = void Function(int done, int total, String label);

/// Test ortamında gerçek WebP karo çözümü olmadan arka plan görseli üretmek
/// için opsiyonel enjeksiyon kancası.
typedef TileRegionImageBuilder = Future<Uint8List> Function({
  required MapTheme theme,
  required double srcLeft,
  required double srcTop,
  required double srcWidth,
  required double srcHeight,
  required int targetZoom,
});

/// Haritanın o anki canlı durumunu (eklenen/taşınan/düzenlenen/silinen pinler,
/// yağmalanmış `✓` rozetleri, `Ekip` Parti Piyonu, aktif Oyuncu/GM görünümü ve
/// Renkli/S-B tema) algılayıp çevrimdışı vektör etiketli PDF üreten motor.
class MapPdfExporter {
  const MapPdfExporter._();

  /// Önerilen dosya adını üretir.
  static String buildFilename({
    required PdfExportFormat format,
    required RoleMode roleMode,
    required MapTheme theme,
    required bool includeOverviewCover,
  }) {
    final roleTag = roleMode == RoleMode.gm ? 'GM' : 'Oyuncu';
    final themeTag = theme == MapTheme.bw ? 'SB' : 'Renkli';
    final now = DateTime.now();
    final dateTag =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final modeTag = switch (format) {
      PdfExportFormat.singleFullMap => 'Tam_Harita',
      PdfExportFormat.grid5x5A4 =>
        includeOverviewCover ? '5x5_26_A4_Indeksli' : '5x5_25_A4',
    };
    return 'Demirbogaz_${modeTag}_${roleTag}_${themeTag}_$dateTag.pdf';
  }

  /// Canlı harita durumundan PDF baytlarını üretir.
  static Future<Uint8List> export({
    required WorldState worldState,
    required List<MetroLineModel> metroLines,
    required List<MetroStationModel> metroStations,
    required List<AgriculturalParkModel> agParks,
    required List<GeoLabelModel> geoLabels,
    required RoleMode roleMode,
    required MapTheme theme,
    required FilterState filterState,
    required PdfExportOptions options,
    PdfProgressCallback? onProgress,
    TileRegionImageBuilder? regionImageBuilder,
  }) async {
    final regularFontData =
        await rootBundle.load('assets/fonts/Inter-Regular.ttf');
    final boldFontData = await rootBundle.load('assets/fonts/Inter-Bold.ttf');
    final fontRegular = pw.Font.ttf(regularFontData);
    final fontBold = pw.Font.ttf(boldFontData);

    final pdf = pw.Document(
      title: 'Demirboğaz v2 Harita',
      author: 'Demirboğaz İnteraktif Harita Uygulaması',
      creator: 'demirbogaz_app',
      theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
    );

    final isBw = theme == MapTheme.bw;
    final visiblePois = _filterExportPois(
      worldState: worldState,
      roleMode: roleMode,
      filterState: filterState,
      includeMicroPois: options.includeMicroPois,
    );

    final totalPages = options.totalMapPages;
    var donePages = 0;

    final imageFn = regionImageBuilder ?? _composeTileRegionPng;

    if (options.format == PdfExportFormat.singleFullMap) {
      onProgress?.call(0, 1, 'Tam harita hazırlanıyor...');
      final bgBytes = await imageFn(
        theme: theme,
        srcLeft: 0,
        srcTop: 0,
        srcWidth: MapConstants.mapWidth,
        srcHeight: MapConstants.mapHeight,
        targetZoom: options.highResTiles ? 4 : 3,
      );
      final bgImage = pw.MemoryImage(bgBytes);

      // Tam harita için 3:2 oranında geniş yatay poster sayfası (A3 yatay ~ 420×297 mm)
      const pageFormat = PdfPageFormat(
        420 * PdfPageFormat.mm,
        297 * PdfPageFormat.mm,
      );
      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(8 * PdfPageFormat.mm),
          build: (ctx) => _buildFullMapPage(
            pwContext: ctx,
            bgImage: bgImage,
            worldState: worldState,
            visiblePois: visiblePois,
            metroLines: metroLines,
            metroStations: metroStations,
            agParks: agParks,
            geoLabels: geoLabels,
            roleMode: roleMode,
            isBw: isBw,
            filterState: filterState,
            options: options,
            fontRegular: fontRegular,
            fontBold: fontBold,
            pageTitle: 'DEMİRBOĞAZ v2 — TAM HARİTA',
            isOverviewCover: false,
          ),
        ),
      );
      donePages = 1;
      onProgress?.call(donePages, totalPages, 'Tamamlandı');
    } else {
      // 5×5 = 25 Parça A4 Yatay (opsiyonel 1 kapak/indeks sayfası ile 26)
      if (options.includeOverviewCover) {
        onProgress?.call(0, totalPages, 'Genel indeks sayfası...');
        final overviewBytes = await imageFn(
          theme: theme,
          srcLeft: 0,
          srcTop: 0,
          srcWidth: MapConstants.mapWidth,
          srcHeight: MapConstants.mapHeight,
          targetZoom: 3,
        );
        final overviewImage = pw.MemoryImage(overviewBytes);
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4.landscape,
            margin: const pw.EdgeInsets.all(7 * PdfPageFormat.mm),
            build: (ctx) => _buildFullMapPage(
              pwContext: ctx,
              bgImage: overviewImage,
              worldState: worldState,
              visiblePois: visiblePois,
              metroLines: metroLines,
              metroStations: metroStations,
              agParks: agParks,
              geoLabels: geoLabels,
              roleMode: roleMode,
              isBw: isBw,
              filterState: filterState,
              options: options,
              fontRegular: fontRegular,
              fontBold: fontBold,
              pageTitle: 'DEMİRBOĞAZ v2 — 5×5 PAFTA İNDEKSİ (A1–E5)',
              isOverviewCover: true,
            ),
          ),
        );
        donePages++;
        onProgress?.call(donePages, totalPages, 'Genel indeks hazır');
        await Future<void>.delayed(Duration.zero);
      }

      const tileZoom = 4; // 900×600 px/pafta (hızlı + net + web bellek dostu)
      final effectiveZoom = options.highResTiles ? 5 : tileZoom;

      for (var row = 0; row < MapConstants.gridRows; row++) {
        for (var col = 0; col < MapConstants.gridCols; col++) {
          final cell = '${MapConstants.gridRowLabels[row]}${col + 1}';
          final indexNum = row * MapConstants.gridCols + col + 1;
          onProgress?.call(
            donePages,
            totalPages,
            'Pafta $cell ($indexNum / 25)...',
          );

          final srcLeft = col * MapConstants.gridCellWidth;
          final srcTop = row * MapConstants.gridCellHeight;
          final cellBytes = await imageFn(
            theme: theme,
            srcLeft: srcLeft,
            srcTop: srcTop,
            srcWidth: MapConstants.gridCellWidth,
            srcHeight: MapConstants.gridCellHeight,
            targetZoom: effectiveZoom,
          );
          final cellImage = pw.MemoryImage(cellBytes);

          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4.landscape,
              margin: options.seamlessPosterMode
                  ? const pw.EdgeInsets.all(4 * PdfPageFormat.mm)
                  : const pw.EdgeInsets.all(7 * PdfPageFormat.mm),
              build: (ctx) => _buildCellPage(
                pwContext: ctx,
                bgImage: cellImage,
                row: row,
                col: col,
                cell: cell,
                indexNum: indexNum,
                srcLeft: srcLeft,
                srcTop: srcTop,
                srcWidth: MapConstants.gridCellWidth,
                srcHeight: MapConstants.gridCellHeight,
                partyToken: worldState.partyToken,
                visiblePois: visiblePois,
                metroLines: metroLines,
                metroStations: metroStations,
                agParks: agParks,
                geoLabels: geoLabels,
                roleMode: roleMode,
                isBw: isBw,
                filterState: filterState,
                options: options,
                fontRegular: fontRegular,
                fontBold: fontBold,
              ),
            ),
          );

          donePages++;
          onProgress?.call(donePages, totalPages, 'Pafta $cell hazır');
          // Arayüz ilerleme çubuğunun akması için event loop'a nefes ver.
          await Future<void>.delayed(Duration.zero);
        }
      }
    }

    return pdf.save();
  }

  static List<PoiModel> _filterExportPois({
    required WorldState worldState,
    required RoleMode roleMode,
    required FilterState filterState,
    required bool includeMicroPois,
  }) {
    final isGm = roleMode == RoleMode.gm;
    final out = <PoiModel>[];
    for (final poi in worldState.allPois) {
      if (poi.isDeleted) continue;
      if (!isGm && poi.visibility == VisibilityScope.gmOnly) continue;
      if (filterState.hideLooted && poi.isLooted) continue;
      if (poi.tier == PoiTier.micro && !includeMicroPois && !poi.isCustom) {
        continue;
      }
      out.add(poi);
    }
    return out;
  }

  /// Asset içindeki WebP karoları belirtilen kaynak piksel dikdörtgeni için
  /// birleştirip PNG baytı olarak döndürür.
  static Future<Uint8List> _composeTileRegionPng({
    required MapTheme theme,
    required double srcLeft,
    required double srcTop,
    required double srcWidth,
    required double srcHeight,
    required int targetZoom,
  }) async {
    final clampedZoom =
        targetZoom.clamp(MapConstants.minZoom, MapConstants.maxNativeZoom);
    final scale = 1.0 / (1 << (MapConstants.maxNativeZoom - clampedZoom));
    final outW = (srcWidth * scale).round().clamp(64, 2400);
    final outH = (srcHeight * scale).round().clamp(64, 1800);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
    );

    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      ui.Paint()
        ..color = theme == MapTheme.bw
            ? const ui.Color(0xFFFFFFFF)
            : const ui.Color(0xFFDFEDF5),
    );

    final tilePxInBase =
        MapConstants.tileSize * (1 << (MapConstants.maxNativeZoom - clampedZoom));
    final (maxCols, maxRows) = MapConstants.tilesGridPerZoom[clampedZoom]!;

    final txStart = (srcLeft / tilePxInBase).floor().clamp(0, maxCols - 1);
    final txEnd = ((srcLeft + srcWidth - 0.01) / tilePxInBase)
        .floor()
        .clamp(0, maxCols - 1);
    final tyStart = (srcTop / tilePxInBase).floor().clamp(0, maxRows - 1);
    final tyEnd = ((srcTop + srcHeight - 0.01) / tilePxInBase)
        .floor()
        .clamp(0, maxRows - 1);

    final themeDir = theme == MapTheme.bw ? 'bw' : 'color';
    final loadedImages = <ui.Image>[];

    try {
      for (var ty = tyStart; ty <= tyEnd; ty++) {
        for (var tx = txStart; tx <= txEnd; tx++) {
          final path = 'assets/tiles/$themeDir/${clampedZoom}_${tx}_$ty.webp';
          final data = await rootBundle.load(path);
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
          final frame = await codec.getNextFrame();
          final img = frame.image;
          loadedImages.add(img);
          codec.dispose();

          final tileWorldX = tx * tilePxInBase.toDouble();
          final tileWorldY = ty * tilePxInBase.toDouble();
          final dstLeft = (tileWorldX - srcLeft) * scale;
          final dstTop = (tileWorldY - srcTop) * scale;
          final dstSize = MapConstants.tileSize.toDouble();

          canvas.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
            ui.Rect.fromLTWH(dstLeft, dstTop, dstSize, dstSize),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }
      }

      final picture = recorder.endRecording();
      final composed = await picture.toImage(outW, outH);
      picture.dispose();
      final byteData =
          await composed.toByteData(format: ui.ImageByteFormat.png);
      composed.dispose();
      if (byteData == null) {
        throw StateError('PDF arka plan görüntüsü oluşturulamadı.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      for (final img in loadedImages) {
        img.dispose();
      }
    }
  }

  static pw.Widget _buildFullMapPage({
    required pw.Context pwContext,
    required pw.MemoryImage bgImage,
    required WorldState worldState,
    required List<PoiModel> visiblePois,
    required List<MetroLineModel> metroLines,
    required List<MetroStationModel> metroStations,
    required List<AgriculturalParkModel> agParks,
    required List<GeoLabelModel> geoLabels,
    required RoleMode roleMode,
    required bool isBw,
    required FilterState filterState,
    required PdfExportOptions options,
    required pw.Font fontRegular,
    required pw.Font fontBold,
    required String pageTitle,
    required bool isOverviewCover,
  }) {
    final roleLabel = roleMode == RoleMode.gm ? 'GM' : 'OYUNCU';
    final themeLabel = isBw ? 'S-B' : 'RENKLİ';
    final accent = isBw ? PdfColors.black : PdfColor.fromInt(0xFF7F1D1D);
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // Üst Başlık Bandı
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  pageTitle,
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: isOverviewCover ? 11.5 : 15,
                    color: accent,
                  ),
                ),
                pw.Text(
                  'Mod: $roleLabel · Tema: $themeLabel · Canlı Değişiklik: ${options.opChangeCount} işlem · Tarih: $dateStr',
                  style: pw.TextStyle(
                    font: fontRegular,
                    fontSize: isOverviewCover ? 6.8 : 8.2,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
            _buildScaleBar(
              meters: 2000,
              label: '2 km',
              widthPt: isOverviewCover ? 52 : 78,
              font: fontBold,
            ),
          ],
        ),
        pw.SizedBox(height: 3 * PdfPageFormat.mm),
        // Harita Tuvali
        pw.Expanded(
          child: pw.AspectRatio(
            aspectRatio: MapConstants.mapWidth / MapConstants.mapHeight,
            child: pw.Stack(
              children: [
                pw.Positioned.fill(
                  child: pw.Image(bgImage, fit: pw.BoxFit.fill),
                ),
                pw.Positioned.fill(
                  child: pw.CustomPaint(
                    painter: (canvas, size) {
                      _paintVectorOverlay(
                        pwContext: pwContext,
                        canvas: canvas,
                        size: size,
                        srcLeft: 0,
                        srcTop: 0,
                        srcWidth: MapConstants.mapWidth,
                        srcHeight: MapConstants.mapHeight,
                        partyToken: worldState.partyToken,
                        visiblePois: visiblePois,
                        metroLines: metroLines,
                        metroStations: metroStations,
                        agParks: agParks,
                        geoLabels: geoLabels,
                        roleMode: roleMode,
                        isBw: isBw,
                        filterState: filterState,
                        isFullMap: true,
                        showGridLines: isOverviewCover || filterState.showGrid5x5,
                        fontRegular: fontRegular,
                        fontBold: fontBold,
                      );
                    },
                  ),
                ),
                pw.Positioned.fill(
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: isBw ? PdfColors.black : PdfColors.blueGrey600,
                        width: 0.9,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        pw.SizedBox(height: 2 * PdfPageFormat.mm),
        // Kısa Alt Lejant
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              '1–10: Büyük Çete Üsleri · M: Metro İstasyonları (M1–M5) · Ekip: Güncel Parti Piyonu · [✓]: Yağmalanmış',
              style: pw.TextStyle(
                font: fontRegular,
                fontSize: isOverviewCover ? 6.2 : 7.4,
                color: PdfColors.grey700,
              ),
            ),
            pw.Text(
              isOverviewCover
                  ? 'Sonraki 25 sayfa: A1..E5 (A4 Yatay)'
                  : 'Lanetli Dünya Sürüm 2.0 · Çevrimdışı PDF Çıktısı',
              style: pw.TextStyle(
                font: fontBold,
                fontSize: isOverviewCover ? 6.2 : 7.4,
                color: accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildCellPage({
    required pw.Context pwContext,
    required pw.MemoryImage bgImage,
    required int row,
    required int col,
    required String cell,
    required int indexNum,
    required double srcLeft,
    required double srcTop,
    required double srcWidth,
    required double srcHeight,
    required PartyTokenModel? partyToken,
    required List<PoiModel> visiblePois,
    required List<MetroLineModel> metroLines,
    required List<MetroStationModel> metroStations,
    required List<AgriculturalParkModel> agParks,
    required List<GeoLabelModel> geoLabels,
    required RoleMode roleMode,
    required bool isBw,
    required FilterState filterState,
    required PdfExportOptions options,
    required pw.Font fontRegular,
    required pw.Font fontBold,
  }) {
    final roleLabel = roleMode == RoleMode.gm ? 'GM' : 'OYUNCU';
    final themeLabel = isBw ? 'S-B' : 'RENKLİ';
    final accent = isBw ? PdfColors.black : PdfColor.fromInt(0xFF7F1D1D);
    final upCell =
        row > 0 ? '${MapConstants.gridRowLabels[row - 1]}${col + 1}' : null;
    final downCell = row < MapConstants.gridRows - 1
        ? '${MapConstants.gridRowLabels[row + 1]}${col + 1}'
        : null;
    final leftCell =
        col > 0 ? '${MapConstants.gridRowLabels[row]}$col' : null;
    final rightCell = col < MapConstants.gridCols - 1
        ? '${MapConstants.gridRowLabels[row]}${col + 2}'
        : null;

    final neighbors = [
      if (upCell != null) '↑ $upCell',
      if (downCell != null) '↓ $downCell',
      if (leftCell != null) '← $leftCell',
      if (rightCell != null) '$rightCell →',
    ].join('  ·  ');

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        if (!options.seamlessPosterMode) ...[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'DEMİRBOĞAZ v2 — PAFTA [$cell]  ($indexNum / 25)',
                style: pw.TextStyle(
                  font: fontBold,
                  fontSize: 11,
                  color: accent,
                ),
              ),
              pw.Text(
                '$roleLabel · $themeLabel  |  Komşu: $neighbors',
                style: pw.TextStyle(
                  font: fontRegular,
                  fontSize: 7.2,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 2 * PdfPageFormat.mm),
        ],
        pw.Expanded(
          child: pw.Stack(
            children: [
              pw.Positioned.fill(
                child: pw.Image(bgImage, fit: pw.BoxFit.fill),
              ),
              pw.Positioned.fill(
                child: pw.CustomPaint(
                  painter: (canvas, size) {
                    _paintVectorOverlay(
                      pwContext: pwContext,
                      canvas: canvas,
                      size: size,
                      srcLeft: srcLeft,
                      srcTop: srcTop,
                      srcWidth: srcWidth,
                      srcHeight: srcHeight,
                      partyToken: partyToken,
                      visiblePois: visiblePois,
                      metroLines: metroLines,
                      metroStations: metroStations,
                      agParks: agParks,
                      geoLabels: geoLabels,
                      roleMode: roleMode,
                      isBw: isBw,
                      filterState: filterState,
                      isFullMap: false,
                      showGridLines: false,
                      fontRegular: fontRegular,
                      fontBold: fontBold,
                    );
                    if (options.seamlessPosterMode) {
                      _paintCutMarks(canvas, size);
                    }
                  },
                ),
              ),
              pw.Positioned.fill(
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(
                      color: options.seamlessPosterMode
                          ? PdfColors.grey500
                          : (isBw ? PdfColors.black : PdfColors.blueGrey600),
                      width: options.seamlessPosterMode ? 0.5 : 0.85,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 1.5 * PdfPageFormat.mm),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              options.seamlessPosterMode
                  ? 'PAFTA [$cell] ($indexNum/25) · $roleLabel/$themeLabel · Komşu: $neighbors · Kesim çizgilerinden hizalayın'
                  : 'Lanetli Dünya 2.0 · Canlı Değişiklik: ${options.opChangeCount} işlem · Ekip piyonu ve [✓] yağma izleri güncel',
              style: pw.TextStyle(
                font: fontRegular,
                fontSize: 6.4,
                color: PdfColors.grey700,
              ),
            ),
            _buildScaleBar(
              meters: 500,
              label: '500 m',
              widthPt: 48,
              font: fontBold,
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildScaleBar({
    required int meters,
    required String label,
    required double widthPt,
    required pw.Font font,
  }) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Container(
          width: widthPt,
          height: 4,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.black, width: 0.7),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(child: pw.Container(color: PdfColors.black)),
              pw.Expanded(child: pw.Container(color: PdfColors.white)),
            ],
          ),
        ),
        pw.SizedBox(width: 4),
        pw.Text(
          label,
          style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.black),
        ),
      ],
    );
  }

  static void _paintCutMarks(PdfGraphics canvas, PdfPoint size) {
    const len = 10.0;
    canvas
      ..setStrokeColor(PdfColors.black)
      ..setLineWidth(0.6);
    // Köşe L kesim işaretleri
    canvas
      ..drawLine(0, 0, len, 0)
      ..drawLine(0, 0, 0, len)
      ..drawLine(size.x, 0, size.x - len, 0)
      ..drawLine(size.x, 0, size.x, len)
      ..drawLine(0, size.y, len, size.y)
      ..drawLine(0, size.y, 0, size.y - len)
      ..drawLine(size.x, size.y, size.x - len, size.y)
      ..drawLine(size.x, size.y, size.x, size.y - len)
      ..strokePath();
  }

  /// Vektörel katmanları (5×5 ızgara, GM halkaları, metro, etiketler, POI'ler,
  /// Parti Piyonu) PDF koordinat sistemine (`y=0` alt, `y=size.y` üst!) çizer.
  static void _paintVectorOverlay({
    required pw.Context pwContext,
    required PdfGraphics canvas,
    required PdfPoint size,
    required double srcLeft,
    required double srcTop,
    required double srcWidth,
    required double srcHeight,
    required PartyTokenModel? partyToken,
    required List<PoiModel> visiblePois,
    required List<MetroLineModel> metroLines,
    required List<MetroStationModel> metroStations,
    required List<AgriculturalParkModel> agParks,
    required List<GeoLabelModel> geoLabels,
    required RoleMode roleMode,
    required bool isBw,
    required FilterState filterState,
    required bool isFullMap,
    required bool showGridLines,
    required pw.Font fontRegular,
    required pw.Font fontBold,
  }) {
    final sx = size.x / srcWidth;
    final sy = size.y / srcHeight;

    double px(double worldX) => (worldX - srcLeft) * sx;
    // PDF Y ekseni yukarı doğru büyür.
    double py(double worldY) => size.y - ((worldY - srcTop) * sy);

    bool inBounds(double wx, double wy, {double pad = 220}) =>
        wx >= srcLeft - pad &&
        wx <= srcLeft + srcWidth + pad &&
        wy >= srcTop - pad &&
        wy <= srcTop + srcHeight + pad;

    canvas.saveContext();
    canvas.drawRect(0, 0, size.x, size.y);
    canvas.clipPath();

    // 1) GM Çete Etki Halkaları
    if (roleMode == RoleMode.gm && filterState.showFactionHalos) {
      for (final f in visiblePois) {
        if (f.tier != PoiTier.faction || (f.influenceRadius ?? 0) <= 0) continue;
        final cx = px(f.x);
        final cy = py(f.y);
        final rx = f.influenceRadius! * sx;
        final ry = f.influenceRadius! * sy;
        final c = f.colorRgb != null && f.colorRgb!.length == 3
            ? PdfColor.fromInt(
                0xFF000000 |
                    ((f.colorRgb![0] & 0xFF) << 16) |
                    ((f.colorRgb![1] & 0xFF) << 8) |
                    (f.colorRgb![2] & 0xFF),
              )
            : PdfColor.fromInt(0xFF334155);
        canvas.saveContext();
        canvas.setStrokeColor(isBw ? PdfColors.grey700 : c);
        canvas.setLineWidth(isFullMap ? 0.8 : 1.1);
        canvas.setLineDashPattern([4, 3]);
        canvas.drawEllipse(cx, cy, rx, ry);
        canvas.strokePath();
        canvas.restoreContext();
      }
    }

    // 2) 5×5 Pafta Izgarası (yalnızca Tam Harita / İndeks)
    if (showGridLines) {
      canvas.saveContext();
      canvas.setStrokeColor(
        isBw ? PdfColors.grey700 : PdfColor.fromInt(0xFF334155),
      );
      canvas.setLineWidth(0.55);
      for (var c = 1; c < MapConstants.gridCols; c++) {
        final gx = px(c * MapConstants.gridCellWidth);
        canvas.drawLine(gx, 0, gx, size.y);
      }
      for (var r = 1; r < MapConstants.gridRows; r++) {
        final gy = py(r * MapConstants.gridCellHeight);
        canvas.drawLine(0, gy, size.x, gy);
      }
      canvas.strokePath();
      canvas.restoreContext();

      // Pafta etiketleri (A1..E5)
      final fontRef = fontBold.getFont(pwContext);
      for (var r = 0; r < MapConstants.gridRows; r++) {
        for (var c = 0; c < MapConstants.gridCols; c++) {
          final lbl = '${MapConstants.gridRowLabels[r]}${c + 1}';
          final lx = px(c * MapConstants.gridCellWidth + 70);
          final ly = py(r * MapConstants.gridCellHeight + 170);
          _drawTextPill(
            canvas,
            fontRef,
            lbl,
            lx,
            ly,
            fontSize: 7.5,
            textColor: isBw ? PdfColors.black : PdfColor.fromInt(0xFF1E293B),
            fillColor: PdfColors.white,
            borderColor: isBw ? PdfColors.black : PdfColors.blueGrey300,
          );
        }
      }
    }

    // 3) Metro Hatları (M1..M5)
    if (filterState.showMetro) {
      for (final line in metroLines) {
        if (line.points.length < 2) continue;
        canvas.saveContext();
        final lineColor =
            isBw ? PdfColors.black : PdfColor.fromInt(line.colorHex);
        final w = isFullMap ? 1.5 : 2.2;
        if (isBw) {
          switch (line.id) {
            case 'M2':
              canvas.setLineWidth(w * 1.4);
            case 'M3':
              canvas.setLineDashPattern([6, 3]);
              canvas.setLineWidth(w);
            case 'M4':
              canvas.setLineDashPattern([2, 2]);
              canvas.setLineWidth(w * 1.1);
            case 'M5':
              canvas.setLineDashPattern([5, 2, 1, 2]);
              canvas.setLineWidth(w * 0.95);
            default:
              canvas.setLineWidth(w * 1.15);
          }
        } else {
          canvas.setLineWidth(w);
        }
        canvas.setStrokeColor(lineColor);
        canvas.setLineCap(PdfLineCap.round);
        canvas.setLineJoin(PdfLineJoin.round);
        canvas.moveTo(px(line.points.first.$1), py(line.points.first.$2));
        for (var i = 1; i < line.points.length; i++) {
          canvas.lineTo(px(line.points[i].$1), py(line.points[i].$2));
        }
        canvas.strokePath();
        if (isBw && line.id == 'M2') {
          canvas.setStrokeColor(PdfColors.white);
          canvas.setLineWidth(w * 0.6);
          canvas.moveTo(px(line.points.first.$1), py(line.points.first.$2));
          for (var i = 1; i < line.points.length; i++) {
            canvas.lineTo(px(line.points[i].$1), py(line.points[i].$2));
          }
          canvas.strokePath();
        }
        canvas.restoreContext();
      }

      // Metro istasyon rozetleri
      final fontBoldRef = fontBold.getFont(pwContext);
      for (final st in metroStations) {
        if (!inBounds(st.x, st.y)) continue;
        final cx = px(st.x);
        final cy = py(st.y);
        final r = isFullMap ? (st.isHub ? 3.2 : 2.3) : (st.isHub ? 5.2 : 4.0);
        final color = isBw
            ? PdfColors.black
            : PdfColor.fromInt(
                MapConstants.metroLineColors[
                        st.lines.isNotEmpty ? st.lines.first : 'M1'] ??
                    0xFF334155,
              );
        canvas
          ..setFillColor(PdfColors.white)
          ..setStrokeColor(color)
          ..setLineWidth(st.isHub ? 1.1 : 0.8)
          ..drawEllipse(cx, cy, r, r)
          ..fillAndStrokePath();
        if (!isFullMap || st.isHub) {
          _drawSimpleText(
            canvas,
            fontBoldRef,
            'M',
            cx - (r * 0.42),
            cy - (r * 0.35),
            fontSize: r * 1.15,
            color: color,
          );
        }
        if (!isFullMap) {
          _drawTextPill(
            canvas,
            fontBoldRef,
            st.name,
            cx + r + 2,
            cy - 2.3,
            fontSize: st.isHub ? 5.8 : 5.1,
            textColor: isBw ? PdfColors.black : PdfColor.fromInt(0xFF1F2937),
            fillColor: PdfColors.white,
          );
        }
      }
    }

    // 4) Coğrafi Etiketler & Tarım Parkları
    final fontRegRef = fontRegular.getFont(pwContext);
    final fontBoldRef = fontBold.getFont(pwContext);
    for (final g in geoLabels) {
      if (!inBounds(g.x, g.y, pad: 400)) continue;
      final isWater = g.kind == 'strait' ||
          g.kind == 'sea' ||
          g.kind == 'bay' ||
          g.kind == 'lake' ||
          g.kind == 'river';
      final color = isBw
          ? PdfColors.grey800
          : (isWater
              ? PdfColor.fromInt(0xFF1E5B8A)
              : PdfColor.fromInt(0xFF335C3E));
      final fs = isFullMap
          ? (g.sizeTier == 1 ? 8.5 : (g.sizeTier == 2 ? 6.8 : 5.4))
          : (g.sizeTier == 1 ? 11.5 : (g.sizeTier == 2 ? 9.0 : 7.5));
      _drawSimpleText(
        canvas,
        fontBoldRef,
        g.name,
        px(g.x) - (g.name.length * fs * 0.24),
        py(g.y),
        fontSize: fs,
        color: color,
      );
    }
    if (!isFullMap) {
      for (final pk in agParks) {
        if (!inBounds(pk.x, pk.y)) continue;
        _drawTextPill(
          canvas,
          fontRegRef,
          pk.name,
          px(pk.x) - (pk.name.length * 1.4),
          py(pk.y),
          fontSize: 5.5,
          textColor: isBw ? PdfColors.black : PdfColor.fromInt(0xFF1B5E20),
          fillColor: PdfColors.white,
        );
      }
    }

    // 5) POI'ler (mikro -> ücra -> ana -> çete sırasıyla üstte kalsın)
    final tierOrder = <PoiTier, int>{
      PoiTier.micro: 0,
      PoiTier.remote: 1,
      PoiTier.major: 2,
      PoiTier.faction: 3,
    };
    final sortedPois = [...visiblePois]
      ..sort((a, b) => (tierOrder[a.tier] ?? 0).compareTo(tierOrder[b.tier] ?? 0));

    for (final poi in sortedPois) {
      if (!inBounds(poi.x, poi.y)) continue;
      if (isFullMap && poi.tier == PoiTier.micro && !poi.isCustom) {
        // Tam haritada yalnızca özel eklenen pinleri göster (kalabalığı önle).
        continue;
      }
      final cx = px(poi.x);
      final cy = py(poi.y);
      final spec = CategoryRegistry.specForCategory(poi.category);
      final baseColor = isBw
          ? PdfColors.black
          : (poi.tier == PoiTier.faction &&
                  poi.colorRgb != null &&
                  poi.colorRgb!.length == 3
              ? PdfColor.fromInt(
                  0xFF000000 |
                      ((poi.colorRgb![0] & 0xFF) << 16) |
                      ((poi.colorRgb![1] & 0xFF) << 8) |
                      (poi.colorRgb![2] & 0xFF),
                )
              : PdfColor.fromInt(spec.colorHex));
      final fillColor = poi.isLooted ? PdfColors.grey400 : baseColor;

      if (poi.tier == PoiTier.faction) {
        final s = isFullMap ? 12.0 : 17.0;
        canvas
          ..setFillColor(fillColor)
          ..setStrokeColor(PdfColors.white)
          ..setLineWidth(1.2)
          ..drawRect(cx - s / 2, cy - s / 2, s, s)
          ..fillAndStrokePath();
        final numText = '${poi.factionNumber ?? ''}';
        _drawSimpleText(
          canvas,
          fontBoldRef,
          numText,
          cx - (numText.length * (isFullMap ? 2.1 : 2.9)),
          cy - (isFullMap ? 2.6 : 3.6),
          fontSize: isFullMap ? 7.5 : 10.0,
          color: PdfColors.white,
        );
        final label = poi.isLooted ? '[✓] ${poi.name}' : poi.name;
        _drawTextPill(
          canvas,
          fontBoldRef,
          label,
          cx - (label.length * (isFullMap ? 1.55 : 2.0)),
          cy - s / 2 - (isFullMap ? 8.0 : 10.0),
          fontSize: isFullMap ? 6.2 : 7.2,
          textColor: isBw ? PdfColors.black : PdfColor.fromInt(0xFF111827),
          fillColor: PdfColors.white,
          borderColor: fillColor,
        );
      } else {
        final isCustomOrMajor = poi.isCustom || poi.tier == PoiTier.major;
        final r = isFullMap
            ? (isCustomOrMajor ? 3.8 : 3.0)
            : (poi.tier == PoiTier.major ? 5.2 : 4.2);
        canvas
          ..setFillColor(fillColor)
          ..setStrokeColor(PdfColors.white)
          ..setLineWidth(0.9)
          ..drawEllipse(cx, cy, r, r)
          ..fillAndStrokePath();

        if (!isFullMap || poi.isCustom || poi.tier == PoiTier.remote) {
          final prefix = poi.isLooted
              ? '[✓] '
              : (poi.isCustom ? '★ ' : '');
          final shortLabel = '$prefix${poi.name}';
          _drawTextPill(
            canvas,
            poi.isCustom || poi.tier == PoiTier.major
                ? fontBoldRef
                : fontRegRef,
            shortLabel,
            cx + r + 2,
            cy - 2.4,
            fontSize: isFullMap
                ? 5.4
                : (poi.tier == PoiTier.major ? 6.2 : 5.4),
            textColor: poi.isLooted
                ? PdfColors.grey600
                : (isBw ? PdfColors.black : PdfColor.fromInt(0xFF111827)),
            fillColor: PdfColors.white,
            borderColor: poi.isCustom ? PdfColor.fromInt(0xFFD97706) : null,
          );
        }
      }
    }

    // 6) Canlı Ekip / Parti Piyonu
    if (filterState.showPartyToken &&
        partyToken != null &&
        inBounds(partyToken.x, partyToken.y)) {
      final cx = px(partyToken.x);
      final cy = py(partyToken.y);
      final r = isFullMap ? 6.0 : 8.5;
      final tokenColor = isBw ? PdfColors.black : PdfColor.fromInt(0xFFD97706);
      canvas
        ..setFillColor(tokenColor)
        ..setStrokeColor(PdfColors.white)
        ..setLineWidth(1.6)
        ..drawEllipse(cx, cy, r, r)
        ..fillAndStrokePath();
      final lbl = '${partyToken.label} · ${partyToken.cell}';
      _drawTextPill(
        canvas,
        fontBoldRef,
        lbl,
        cx - (lbl.length * 1.9),
        cy - r - 9.0,
        fontSize: isFullMap ? 6.0 : 7.0,
        textColor: isBw ? PdfColors.black : PdfColor.fromInt(0xFF92400E),
        fillColor: PdfColors.white,
        borderColor: tokenColor,
      );
    }

    canvas.restoreContext();
  }

  static void _drawSimpleText(
    PdfGraphics canvas,
    PdfFont font,
    String text,
    double x,
    double y, {
    required double fontSize,
    required PdfColor color,
  }) {
    if (text.isEmpty) return;
    canvas.saveContext();
    canvas.setFillColor(color);
    canvas.drawString(font, fontSize, text, x, y);
    canvas.restoreContext();
  }

  static void _drawTextPill(
    PdfGraphics canvas,
    PdfFont font,
    String text,
    double x,
    double y, {
    required double fontSize,
    required PdfColor textColor,
    required PdfColor fillColor,
    PdfColor? borderColor,
  }) {
    if (text.isEmpty) return;
    final approxWidth = math.max(10.0, text.length * fontSize * 0.54);
    final padX = 2.0;
    final padY = 1.4;
    final rectH = fontSize + padY * 2;
    canvas.saveContext();
    canvas.setFillColor(fillColor);
    canvas.drawRRect(x - padX, y - padY, approxWidth + padX * 2, rectH, 1.5, 1.5);
    if (borderColor != null) {
      canvas.setStrokeColor(borderColor);
      canvas.setLineWidth(0.5);
      canvas.fillAndStrokePath();
    } else {
      canvas.fillPath();
    }
    canvas.setFillColor(textColor);
    canvas.drawString(font, fontSize, text, x, y + 0.5);
    canvas.restoreContext();
  }
}
