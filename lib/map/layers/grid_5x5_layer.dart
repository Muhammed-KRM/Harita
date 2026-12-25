import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// İsteğe bağlı 5×5 baskı atlası pafta ızgarası (`A1..E5`, 1800×1200 px).
class Grid5x5Layer extends StatelessWidget {
  final bool isBw;

  const Grid5x5Layer({
    super.key,
    required this.isBw,
  });

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return IgnorePointer(
      child: CustomPaint(
        painter: _Grid5x5Painter(camera: camera, isBw: isBw),
        size: Size.infinite,
      ),
    );
  }
}

class _Grid5x5Painter extends CustomPainter {
  final MapCamera camera;
  final bool isBw;

  const _Grid5x5Painter({
    required this.camera,
    required this.isBw,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final lineColor = isBw
        ? const Color(0xFF111111).withValues(alpha: 0.45)
        : const Color(0xFF334155).withValues(alpha: 0.34);
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final topLeft =
        camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(0, 0));
    final bottomRight = camera.latLngToScreenOffset(
      CoordConverter.pixelToLatLng(MapConstants.mapWidth, MapConstants.mapHeight),
    );

    for (var col = 0; col <= MapConstants.gridCols; col++) {
      final x = col * MapConstants.gridCellWidth;
      final p = camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(x, 0));
      canvas.drawLine(
        Offset(p.dx, topLeft.dy),
        Offset(p.dx, bottomRight.dy),
        linePaint,
      );
    }

    for (var row = 0; row <= MapConstants.gridRows; row++) {
      final y = row * MapConstants.gridCellHeight;
      final p = camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(0, y));
      canvas.drawLine(
        Offset(topLeft.dx, p.dy),
        Offset(bottomRight.dx, p.dy),
        linePaint,
      );
    }

    final textColor = isBw
        ? const Color(0xFF111111).withValues(alpha: 0.65)
        : const Color(0xFF1E293B).withValues(alpha: 0.58);

    for (var row = 0; row < MapConstants.gridRows; row++) {
      for (var col = 0; col < MapConstants.gridCols; col++) {
        final label = '${MapConstants.gridRowLabels[row]}${col + 1}';
        final px = col * MapConstants.gridCellWidth + 56;
        final py = row * MapConstants.gridCellHeight + 56;
        final pos =
            camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(px, py));

        final painter = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              fontFamily: 'DemirbogazSans',
              fontSize: (11 + camera.zoom * 1.4).clamp(11.0, 18.0),
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        // Okunaklı beyaz arka plan hapı.
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: pos + Offset(painter.width / 2, painter.height / 2),
            width: painter.width + 10,
            height: painter.height + 4,
          ),
          const Radius.circular(4),
        );
        canvas.drawRRect(
          pill,
          Paint()..color = Colors.white.withValues(alpha: 0.72),
        );
        painter.paint(canvas, pos);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Grid5x5Painter oldDelegate) =>
      oldDelegate.isBw != isBw ||
      oldDelegate.camera.zoom != camera.zoom ||
      oldDelegate.camera.center != camera.center ||
      oldDelegate.camera.nonRotatedSize != camera.nonRotatedSize;
}
