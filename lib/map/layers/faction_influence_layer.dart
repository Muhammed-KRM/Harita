import 'dart:math' as math;

import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// Yalnızca **GM Modu**'nda ve ayar açıkken çizilen 10 çete etki halkası.
///
/// - Renkli mod: yumuşak yarı saydam dolgu + ince renkli kenar çizgisi
/// - S-B mod: dolgusuz ince kesikli siyah halka
class FactionInfluenceLayer extends StatelessWidget {
  final List<PoiModel> allPois;
  final bool isBw;

  const FactionInfluenceLayer({
    super.key,
    required this.allPois,
    required this.isBw,
  });

  @override
  Widget build(BuildContext context) {
    final factions = allPois
        .where(
          (p) =>
              !p.isDeleted &&
              p.tier == PoiTier.faction &&
              (p.influenceRadius ?? 0) > 0,
        )
        .toList(growable: false);

    if (factions.isEmpty) return const SizedBox.shrink();

    final camera = MapCamera.of(context);
    return IgnorePointer(
      child: CustomPaint(
        painter: _FactionHaloPainter(
          factions: factions,
          isBw: isBw,
          camera: camera,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _FactionHaloPainter extends CustomPainter {
  final List<PoiModel> factions;
  final bool isBw;
  final MapCamera camera;

  const _FactionHaloPainter({
    required this.factions,
    required this.isBw,
    required this.camera,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in factions) {
      final radiusPx = f.influenceRadius ?? 0;
      if (radiusPx <= 0) continue;

      final centerOffset =
          camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(f.x, f.y));
      final edgeOffset = camera.latLngToScreenOffset(
        CoordConverter.pixelToLatLng(f.x + radiusPx, f.y),
      );
      final screenRadius = (edgeOffset.dx - centerOffset.dx).abs();
      if (screenRadius < 4) continue;

      final color = f.colorRgb != null && f.colorRgb!.length == 3
          ? Color.fromARGB(255, f.colorRgb![0], f.colorRgb![1], f.colorRgb![2])
          : const Color(0xFF37474F);

      if (!isBw) {
        canvas.drawCircle(
          centerOffset,
          screenRadius,
          Paint()
            ..color = color.withValues(alpha: 0.11)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          centerOffset,
          screenRadius,
          Paint()
            ..color = color.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      } else {
        final rect = Rect.fromCircle(center: centerOffset, radius: screenRadius);
        final stroke = Paint()
          ..color = const Color(0xFF1F2937).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3;
        final dashCount = math.max(18, (screenRadius * 0.45).round());
        final sweep = (2 * math.pi) / dashCount;
        for (var i = 0; i < dashCount; i++) {
          canvas.drawArc(rect, i * sweep, sweep * 0.52, false, stroke);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FactionHaloPainter oldDelegate) =>
      oldDelegate.isBw != isBw ||
      oldDelegate.camera.zoom != camera.zoom ||
      oldDelegate.camera.center != camera.center ||
      oldDelegate.camera.nonRotatedSize != camera.nonRotatedSize ||
      oldDelegate.factions != factions;
}
