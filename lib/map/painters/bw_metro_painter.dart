import 'dart:math' as math;

import 'package:demirbogaz_app/domain/models/metro_model.dart';
import 'package:flutter/rendering.dart';
import 'package:latlong2/latlong.dart' show LatLng;

/// Harita piksel `(x, y)` noktasını güncel ekran `Offset` değerine çevirir.
typedef PixelProjector = Offset Function(double x, double y);

/// Demirboğaz v2 `M1..M5` metro hatlarını Renkli veya Kartografik S-B desen
/// sistemiyle çizen yüksek performanslı [CustomPainter].
///
/// S-B desen kuralları:
/// - `M1`: Kalın düz siyah
/// - `M2`: İçi beyaz oyuk, çift kenarlı siyah (hollow cased)
/// - `M3`: Kalın uzun kesikli
/// - `M4`: Demiryolu dikey tırnaklı (`cross-tick`)
/// - `M5`: Nokta-çizgi (`— · —`)
/// - Su altı / tünel segmentleri (`isTunnel == true`): Her iki temada ince noktalı.
class MetroLinesPainter extends CustomPainter {
  final List<MetroLineModel> lines;
  final bool isBw;
  final double zoom;
  final LatLng cameraCenter;
  final Size cameraSize;
  final PixelProjector project;

  const MetroLinesPainter({
    required this.lines,
    required this.isBw,
    required this.zoom,
    required this.cameraCenter,
    required this.cameraSize,
    required this.project,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleFactor = (0.72 + (zoom * 0.14)).clamp(0.72, 1.45);
    final baseStroke = 3.2 * scaleFactor;

    for (final line in lines) {
      final segments = line.segments.isNotEmpty
          ? line.segments
          : [MetroSegment(points: line.points)];

      for (final seg in segments) {
        if (seg.points.length < 2) continue;
        final pts = [
          for (final p in seg.points) project(p.$1, p.$2),
        ];

        if (seg.isTunnel) {
          _drawTunnelDotted(
            canvas,
            pts,
            color: isBw ? const Color(0xFF1A1A1A) : Color(line.colorHex),
            strokeWidth: baseStroke * 0.78,
          );
          continue;
        }

        if (isBw) {
          _drawBwLine(canvas, line.id, pts, baseStroke);
        } else {
          _drawColorLine(canvas, Color(line.colorHex), pts, baseStroke);
        }
      }
    }
  }

  void _drawColorLine(
    Canvas canvas,
    Color color,
    List<Offset> pts,
    double strokeWidth,
  ) {
    final path = _buildPath(pts);

    // Okunaklılık için ince beyaz hale (casing).
    final haloPaint = Paint()
      ..color = const Color(0xE8FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, haloPaint);

    final mainPaint = Paint()
      ..color = color.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, mainPaint);
  }

  void _drawBwLine(
    Canvas canvas,
    String lineId,
    List<Offset> pts,
    double baseStroke,
  ) {
    const black = Color(0xFF111111);
    const white = Color(0xFFFFFFFF);
    final path = _buildPath(pts);

    switch (lineId) {
      case 'M1':
        // Kalın düz siyah + ince beyaz ayırıcı hale.
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xE0FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke + 2.4
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = black
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke * 1.15
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );

      case 'M2':
        // İçi boş beyaz çekirdekli çift kenarlı siyah (hollow cased).
        canvas.drawPath(
          path,
          Paint()
            ..color = black
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke * 1.65
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = white
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke * 0.78
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );

      case 'M3':
        // Kalın uzun kesikli.
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xE0FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke + 2.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        _drawDashedPolyline(
          canvas,
          pts,
          pattern: [baseStroke * 4.2, baseStroke * 2.2],
          paint: Paint()
            ..color = black
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke * 1.05
            ..strokeCap = StrokeCap.butt,
        );

      case 'M4':
        // Demiryolu dikey tırnaklı (cross-tick).
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xD8FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke + 2.0
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = black
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke * 0.7
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        _drawCrossTicks(
          canvas,
          pts,
          spacing: baseStroke * 3.1,
          halfTickLength: baseStroke * 1.45,
          paint: Paint()
            ..color = black
            ..style = PaintingStyle.stroke
            ..strokeWidth = (baseStroke * 0.45).clamp(1.1, 2.2)
            ..strokeCap = StrokeCap.square,
        );

      case 'M5':
      default:
        // Nokta-çizgi (— · —).
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xE0FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke + 2.0
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        _drawDashedPolyline(
          canvas,
          pts,
          pattern: [
            baseStroke * 3.4,
            baseStroke * 1.6,
            baseStroke * 0.7,
            baseStroke * 1.6,
          ],
          paint: Paint()
            ..color = black
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke * 0.95
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  void _drawTunnelDotted(
    Canvas canvas,
    List<Offset> pts, {
    required Color color,
    required double strokeWidth,
  }) {
    _drawDashedPolyline(
      canvas,
      pts,
      pattern: [strokeWidth * 0.9, strokeWidth * 1.9],
      paint: Paint()
        ..color = color.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  Path _buildPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    return path;
  }

  void _drawDashedPolyline(
    Canvas canvas,
    List<Offset> pts, {
    required List<double> pattern,
    required Paint paint,
  }) {
    var patternIndex = 0;
    var drawing = true;
    var remaining = pattern[0];

    for (var i = 0; i < pts.length - 1; i++) {
      final start = pts[i];
      final end = pts[i + 1];
      final dx = end.dx - start.dx;
      final dy = end.dy - start.dy;
      final segLen = math.sqrt(dx * dx + dy * dy);
      if (segLen <= 0.001) continue;

      final ux = dx / segLen;
      final uy = dy / segLen;
      var cursor = 0.0;

      while (cursor < segLen) {
        final step = math.min(remaining, segLen - cursor);
        if (drawing) {
          final p1 = Offset(start.dx + ux * cursor, start.dy + uy * cursor);
          final p2 = Offset(
            start.dx + ux * (cursor + step),
            start.dy + uy * (cursor + step),
          );
          canvas.drawLine(p1, p2, paint);
        }
        cursor += step;
        remaining -= step;
        if (remaining <= 0.001) {
          patternIndex = (patternIndex + 1) % pattern.length;
          drawing = patternIndex.isEven;
          remaining = pattern[patternIndex];
        }
      }
    }
  }

  void _drawCrossTicks(
    Canvas canvas,
    List<Offset> pts, {
    required double spacing,
    required double halfTickLength,
    required Paint paint,
  }) {
    var distToNext = spacing * 0.5;
    for (var i = 0; i < pts.length - 1; i++) {
      final start = pts[i];
      final end = pts[i + 1];
      final dx = end.dx - start.dx;
      final dy = end.dy - start.dy;
      final segLen = math.sqrt(dx * dx + dy * dy);
      if (segLen <= 0.001) continue;

      final ux = dx / segLen;
      final uy = dy / segLen;
      final nx = -uy;
      final ny = ux;
      var cursor = distToNext;

      while (cursor <= segLen) {
        final cx = start.dx + ux * cursor;
        final cy = start.dy + uy * cursor;
        canvas.drawLine(
          Offset(cx - nx * halfTickLength, cy - ny * halfTickLength),
          Offset(cx + nx * halfTickLength, cy + ny * halfTickLength),
          paint,
        );
        cursor += spacing;
      }
      distToNext = cursor - segLen;
    }
  }

  @override
  bool shouldRepaint(covariant MetroLinesPainter oldDelegate) =>
      oldDelegate.isBw != isBw ||
      oldDelegate.zoom != zoom ||
      oldDelegate.cameraCenter != cameraCenter ||
      oldDelegate.cameraSize != cameraSize ||
      oldDelegate.lines != lines;
}
