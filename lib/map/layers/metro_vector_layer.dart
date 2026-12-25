import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/models/metro_model.dart';
import 'package:demirbogaz_app/map/painters/bw_metro_painter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// `M1..M5` metro hatlarını (Renkli / S-B desenli) ve 30 `M` istasyon rozetini
/// çizen vektör katmanı.
class MetroVectorLayer extends StatelessWidget {
  final List<MetroLineModel> lines;
  final List<MetroStationModel> stations;
  final bool isBw;

  const MetroVectorLayer({
    super.key,
    required this.lines,
    required this.stations,
    required this.isBw,
  });

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty && stations.isEmpty) {
      return const SizedBox.shrink();
    }

    final camera = MapCamera.of(context);
    final zoom = camera.zoom;
    final showStationLabels = zoom >= 2.2;

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: MetroLinesPainter(
                lines: lines,
                isBw: isBw,
                zoom: zoom,
                cameraCenter: camera.center,
                cameraSize: camera.nonRotatedSize,
                project: (x, y) =>
                    camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(x, y)),
              ),
              size: Size.infinite,
            ),
          ),
          // 30 istasyon rozeti + aktarma (hub) halkaları
          for (final st in stations)
            _buildStationBadge(camera, st, showStationLabels),
        ],
      ),
    );
  }

  Widget _buildStationBadge(
    MapCamera camera,
    MetroStationModel st,
    bool showLabel,
  ) {
    final pos = camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(st.x, st.y));
    final size = st.isHub ? 19.0 : 14.5;
    final primaryLineColor = st.lines.isNotEmpty
        ? Color(MapConstants.metroLineColors[st.lines.first] ?? 0xFF374151)
        : const Color(0xFF374151);

    return Positioned(
      left: pos.dx - (size / 2),
      top: pos.dy - (size / 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isBw ? const Color(0xFF111111) : primaryLineColor,
                width: st.isHub ? 2.6 : 1.9,
              ),
              boxShadow: st.isHub && !isBw
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 3,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                'M',
                style: TextStyle(
                  fontFamily: 'DemirbogazSans',
                  fontSize: st.isHub ? 9.5 : 7.8,
                  fontWeight: FontWeight.w700,
                  color: isBw ? const Color(0xFF111111) : primaryLineColor,
                  height: 1.0,
                ),
              ),
            ),
          ),
          if (showLabel || st.isHub && camera.zoom >= 1.8)
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: Stack(
                children: [
                  Text(
                    st.name,
                    style: TextStyle(
                      fontFamily: 'DemirbogazSans',
                      fontSize: st.isHub ? 10.0 : 9.0,
                      fontWeight: st.isHub ? FontWeight.w700 : FontWeight.w600,
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 2.8
                        ..strokeJoin = StrokeJoin.round
                        ..color = Colors.white,
                    ),
                  ),
                  Text(
                    st.name,
                    style: TextStyle(
                      fontFamily: 'DemirbogazSans',
                      fontSize: st.isHub ? 10.0 : 9.0,
                      fontWeight: st.isHub ? FontWeight.w700 : FontWeight.w600,
                      color: isBw ? Colors.black : const Color(0xFF1F2937),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
