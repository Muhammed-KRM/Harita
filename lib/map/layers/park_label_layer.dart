import 'dart:math' as math;

import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/models/park_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// Tarım parkları (`ag_parks`) ve coğrafi etiketleri (`geo_labels`) beyaz
/// hale + italik yumuşak opaklıkla gösteren katman.
class ParkLabelLayer extends StatelessWidget {
  final List<AgriculturalParkModel> parks;
  final List<GeoLabelModel> geoLabels;
  final bool isBw;

  const ParkLabelLayer({
    super.key,
    required this.parks,
    required this.geoLabels,
    required this.isBw,
  });

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final zoom = camera.zoom;
    final parkOpacity = ((zoom - 1.1) / 1.0).clamp(0.0, 0.85);
    final geoOpacity = (0.85 - (zoom - 3.6) * 0.18).clamp(0.28, 0.85);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final g in geoLabels)
            _buildGeoLabel(camera, g, geoOpacity),
          if (parkOpacity > 0.05)
            for (final p in parks)
              _buildParkLabel(camera, p, parkOpacity),
        ],
      ),
    );
  }

  Widget _buildGeoLabel(MapCamera camera, GeoLabelModel g, double opacity) {
    final pos = camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(g.x, g.y));
    final isWater = g.kind == 'strait' ||
        g.kind == 'sea' ||
        g.kind == 'bay' ||
        g.kind == 'lake' ||
        g.kind == 'river';
    final baseFontSize = switch (g.sizeTier) {
      1 => 15.5,
      2 => 12.2,
      _ => 10.2,
    };
    final textColor = isBw
        ? const Color(0xFF1F2937).withValues(alpha: opacity * 0.82)
        : (isWater
            ? const Color(0xFF1E5B8A).withValues(alpha: opacity)
            : const Color(0xFF335C3E).withValues(alpha: opacity));

    return Positioned(
      left: pos.dx - 110,
      top: pos.dy - 14,
      width: 220,
      child: Transform.rotate(
        angle: g.angle * math.pi / 180.0,
        child: Center(
          child: _ItalicHaloText(
            text: g.name,
            fontSize: (baseFontSize + (camera.zoom - 1.2) * 1.1).clamp(9.5, 22.0),
            color: textColor,
            letterSpacing: g.sizeTier == 1 ? 2.2 : 1.0,
            fontWeight: g.sizeTier == 1 ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildParkLabel(
    MapCamera camera,
    AgriculturalParkModel p,
    double opacity,
  ) {
    final pos = camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(p.x, p.y));
    final color = isBw
        ? const Color(0xFF262626).withValues(alpha: opacity)
        : const Color(0xFF1B5E20).withValues(alpha: opacity);

    return Positioned(
      left: pos.dx - 90,
      top: pos.dy - 10,
      width: 180,
      child: Center(
        child: _ItalicHaloText(
          text: p.name,
          fontSize: 10.4,
          color: color,
          letterSpacing: 0.2,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ItalicHaloText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color color;
  final double letterSpacing;
  final FontWeight fontWeight;

  const _ItalicHaloText({
    required this.text,
    required this.fontSize,
    required this.color,
    required this.letterSpacing,
    required this.fontWeight,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'DemirbogazSans',
      fontSize: fontSize,
      fontStyle: FontStyle.italic,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
      height: 1.1,
    );

    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.0
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.white.withValues(alpha: 0.85),
          ),
        ),
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: style,
        ),
      ],
    );
  }
}
