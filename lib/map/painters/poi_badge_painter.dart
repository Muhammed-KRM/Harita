import 'dart:math' as math;

import 'package:demirbogaz_app/core/constants/category_registry.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:material_ui/material_ui.dart';

/// POI rozetlerini Renkli dairesel simge veya Kartografik S-B şekil kodlu
/// geometri olarak çizen bileşen.
///
/// S-B şekil kodlaması:
/// - Sağlık: Kare (`+`)
/// - Enerji / Yakıt: Elmas
/// - Sanayi / Hırdavat / Oto: Beşgen
/// - Kamu / Güvenlik: Üçgen
/// - Ticari / Gıda / Su / Hizmet: Daire
/// - Çete / Sığınak / Teknoloji: Çift kenarlı kare
/// - Ücra nokta: Kesikli daire
class PoiBadgeWidget extends StatelessWidget {
  final PoiModel poi;
  final bool isBw;
  final bool isHighlighted;
  final bool showLabel;
  final double size;

  const PoiBadgeWidget({
    super.key,
    required this.poi,
    required this.isBw,
    this.isHighlighted = false,
    this.showLabel = false,
    this.size = 28,
  });

  /// Kategori veya POI'nin `iconKey` alanına karşılık gelen Material simgesi.
  static IconData iconForKey(String iconKey) => switch (iconKey) {
        'cross' => Icons.local_hospital_rounded,
        'wrench' => Icons.build_rounded,
        'bag' => Icons.shopping_bag_rounded,
        'flame' => Icons.local_gas_station_rounded,
        'bolt' => Icons.bolt_rounded,
        'shield' => Icons.shield_rounded,
        'gear' => Icons.settings_rounded,
        'chip' => Icons.memory_rounded,
        'drop' => Icons.water_drop_rounded,
        'columns' => Icons.account_balance_rounded,
        'building' => Icons.apartment_rounded,
        'warehouse' => Icons.warehouse_rounded,
        'crate' => Icons.inventory_2_rounded,
        'factory' => Icons.factory_rounded,
        'flag' => Icons.flag_rounded,
        _ => Icons.place_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final spec = CategoryRegistry.specForCategory(poi.category);
    final factionColor = poi.colorRgb != null && poi.colorRgb!.length == 3
        ? Color.fromARGB(255, poi.colorRgb![0], poi.colorRgb![1], poi.colorRgb![2])
        : Color(spec.colorHex);
    final fillColor = isBw ? Colors.white : factionColor;
    final strokeColor = isBw
        ? const Color(0xFF111111)
        : (poi.tier == PoiTier.faction ? const Color(0xFF111111) : Colors.white);
    final glyphColor = isBw ? const Color(0xFF111111) : Colors.white;
    final opacity = poi.isLooted ? 0.45 : 1.0;

    final double badgeSize = switch (poi.tier) {
      PoiTier.faction => size * 1.24,
      PoiTier.major => size * 1.08,
      PoiTier.remote => size * 0.96,
      PoiTier.micro => size * 0.88,
    };

    final BwShape shape = poi.tier == PoiTier.faction
        ? BwShape.doubleSquare
        : (poi.category == 'tech' ? BwShape.doubleSquare : spec.bwShape);

    final Widget coreBadge = SizedBox(
      width: badgeSize + 10,
      height: badgeSize + 10,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isHighlighted)
            Container(
              width: badgeSize + 10,
              height: badgeSize + 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isBw ? Colors.black : const Color(0xFFFFB300),
                  width: 3,
                ),
                color: isBw
                    ? Colors.black.withValues(alpha: 0.08)
                    : const Color(0xFFFFB300).withValues(alpha: 0.22),
              ),
            ),
          SizedBox(
            width: badgeSize,
            height: badgeSize,
            child: CustomPaint(
              painter: _PoiShapePainter(
                shape: isBw ? shape : _colorShapeForTier(poi.tier),
                fillColor: fillColor,
                strokeColor: strokeColor,
                strokeWidth: isBw ? 2.0 : (poi.tier == PoiTier.faction ? 2.2 : 1.8),
                isBw: isBw,
              ),
              child: Center(
                child: poi.tier == PoiTier.faction && poi.factionNumber != null
                    ? Text(
                        '${poi.factionNumber}',
                        style: TextStyle(
                          fontFamily: 'DemirbogazSans',
                          fontSize: badgeSize * 0.44,
                          fontWeight: FontWeight.w700,
                          color: glyphColor,
                          height: 1.0,
                        ),
                      )
                    : Icon(
                        iconForKey(poi.iconKey),
                        size: badgeSize * 0.54,
                        color: glyphColor,
                      ),
              ),
            ),
          ),
          if (poi.visibility == VisibilityScope.gmOnly)
            Positioned(
              left: 0,
              top: 0,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: isBw ? Colors.black : const Color(0xFF4527A0),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.2),
                ),
                child: const Icon(
                  Icons.visibility_off_rounded,
                  size: 8,
                  color: Colors.white,
                ),
              ),
            ),
          if (poi.isLooted)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: isBw ? Colors.black : const Color(0xFF2E7D32),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.2),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 9.5,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );

    return Opacity(
      opacity: opacity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          coreBadge,
          if (showLabel)
            _HaloLabel(
              text: poi.name,
              isFaction: poi.tier == PoiTier.faction,
              isBw: isBw,
              isLooted: poi.isLooted,
            ),
        ],
      ),
    );
  }

  BwShape _colorShapeForTier(PoiTier tier) => switch (tier) {
        PoiTier.faction => BwShape.square,
        PoiTier.remote => BwShape.diamond,
        _ => BwShape.circle,
      };
}

class _HaloLabel extends StatelessWidget {
  final String text;
  final bool isFaction;
  final bool isBw;
  final bool isLooted;

  const _HaloLabel({
    required this.text,
    required this.isFaction,
    required this.isBw,
    required this.isLooted,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontFamily: 'DemirbogazSans',
      fontSize: isFaction ? 11.5 : 10.2,
      fontWeight: isFaction ? FontWeight.w700 : FontWeight.w600,
      color: isBw ? Colors.black : const Color(0xFF1F2937),
      decoration: isLooted ? TextDecoration.lineThrough : null,
      height: 1.15,
    );

    return Transform.translate(
      offset: const Offset(0, -1),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textStyle.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3.2
                ..strokeJoin = StrokeJoin.round
                ..color = Colors.white,
            ),
          ),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textStyle,
          ),
        ],
      ),
    );
  }
}

class _PoiShapePainter extends CustomPainter {
  final BwShape shape;
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;
  final bool isBw;

  const _PoiShapePainter({
    required this.shape,
    required this.fillColor,
    required this.strokeColor,
    required this.strokeWidth,
    required this.isBw,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final r = math.min(size.width, size.height) * 0.46;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round;

    switch (shape) {
      case BwShape.circle:
        canvas.drawCircle(center, r, fillPaint);
        canvas.drawCircle(center, r, strokePaint);

      case BwShape.dashedCircle:
        canvas.drawCircle(center, r, fillPaint);
        const dashes = 8;
        final dashRect = Rect.fromCircle(center: center, radius: r);
        const sweep = (2 * math.pi) / dashes;
        for (var i = 0; i < dashes; i++) {
          canvas.drawArc(dashRect, i * sweep, sweep * 0.56, false, strokePaint);
        }

      case BwShape.square:
        final rr = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: r * 1.9, height: r * 1.9),
          const Radius.circular(3.5),
        );
        canvas.drawRRect(rr, fillPaint);
        canvas.drawRRect(rr, strokePaint);

      case BwShape.doubleSquare:
        final outer = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: r * 2.0, height: r * 2.0),
          const Radius.circular(3.5),
        );
        final inner = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: r * 1.48, height: r * 1.48),
          const Radius.circular(2.0),
        );
        canvas.drawRRect(outer, fillPaint);
        canvas.drawRRect(outer, strokePaint);
        canvas.drawRRect(
          inner,
          Paint()
            ..color = isBw ? const Color(0xFF111111) : strokeColor.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );

      case BwShape.diamond:
        final path = Path()
          ..moveTo(center.dx, center.dy - r * 1.08)
          ..lineTo(center.dx + r * 1.08, center.dy)
          ..lineTo(center.dx, center.dy + r * 1.08)
          ..lineTo(center.dx - r * 1.08, center.dy)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);

      case BwShape.pentagon:
        final path = _polygonPath(center, r * 1.08, 5, -math.pi / 2);
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);

      case BwShape.triangle:
        final path = _polygonPath(center, r * 1.14, 3, -math.pi / 2);
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
    }
  }

  Path _polygonPath(Offset center, double radius, int sides, double startAngle) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = startAngle + (2 * math.pi * i) / sides;
      final pt = Offset(
        center.dx + radius * math.cos(a),
        center.dy + radius * math.sin(a),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _PoiShapePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.isBw != isBw;
}
