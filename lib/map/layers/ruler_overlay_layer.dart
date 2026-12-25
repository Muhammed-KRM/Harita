import 'dart:async';

import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';
import 'package:demirbogaz_app/editor/poi_drag_handler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// Mesafe cetveli, 4 saniyelik animasyonlu `PING_MARKER` halkaları ve kalıcı
/// sürüklenebilir ekip/parti piyonunu (`PartyToken`, varsayılan `(4500, 3000)`)
/// gösteren üst etkileşim katmanı.
class RulerOverlayLayer extends StatefulWidget {
  final (double x, double y)? rulerStart;
  final (double x, double y)? rulerEnd;
  final List<PingMarker> pings;
  final PartyTokenModel? partyToken;
  final bool showPartyToken;
  final bool canMovePartyToken;
  final bool isBw;
  final void Function(double newX, double newY)? onPartyTokenMoved;

  const RulerOverlayLayer({
    super.key,
    this.rulerStart,
    this.rulerEnd,
    required this.pings,
    this.partyToken,
    required this.showPartyToken,
    required this.canMovePartyToken,
    required this.isBw,
    this.onPartyTokenMoved,
  });

  @override
  State<RulerOverlayLayer> createState() => _RulerOverlayLayerState();
}

class _RulerOverlayLayerState extends State<RulerOverlayLayer> {
  Timer? _pingTick;
  Offset _tokenDragDelta = Offset.zero;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant RulerOverlayLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTimer();
  }

  void _syncTimer() {
    if (widget.pings.isNotEmpty) {
      _pingTick ??= Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (mounted) setState(() {});
      });
    } else {
      _pingTick?.cancel();
      _pingTick = null;
    }
  }

  @override
  void dispose() {
    _pingTick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1) Cetvel çizgisi & animasyonlu PING halkaları
        IgnorePointer(
          child: CustomPaint(
            painter: _RulerAndPingPainter(
              camera: camera,
              rulerStart: widget.rulerStart,
              rulerEnd: widget.rulerEnd,
              pings: widget.pings,
              nowMs: nowMs,
              isBw: widget.isBw,
            ),
            size: Size.infinite,
          ),
        ),

        // 2) Cetvel mesafe rozeti
        if (widget.rulerStart != null && widget.rulerEnd != null)
          _buildRulerBadge(camera, widget.rulerStart!, widget.rulerEnd!),

        // 3) Kalıcı sürüklenebilir Ekip / Parti Piyonu
        if (widget.showPartyToken && widget.partyToken != null)
          _buildPartyToken(camera, widget.partyToken!),
      ],
    );
  }

  Widget _buildRulerBadge(
    MapCamera camera,
    (double x, double y) start,
    (double x, double y) end,
  ) {
    final p1 =
        camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(start.$1, start.$2));
    final p2 =
        camera.latLngToScreenOffset(CoordConverter.pixelToLatLng(end.$1, end.$2));
    final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
    final distMeters =
        CoordConverter.distanceMeters(start.$1, start.$2, end.$1, end.$2);
    final label = CoordConverter.formatDistance(distMeters);

    return Positioned(
      left: mid.dx - 52,
      top: mid.dy - 30,
      width: 104,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: widget.isBw ? Colors.black : const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'DemirbogazSans',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPartyToken(MapCamera camera, PartyTokenModel token) {
    final pos = camera
        .latLngToScreenOffset(CoordConverter.pixelToLatLng(token.x, token.y));
    final visual = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: widget.isBw ? Colors.black : const Color(0xFFD97706),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(
            Icons.groups_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.isBw ? Colors.black : const Color(0xFFD97706),
              width: 1,
            ),
          ),
          child: Text(
            '${token.label} · ${token.cell}',
            style: TextStyle(
              fontFamily: 'DemirbogazSans',
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: widget.isBw ? Colors.black : const Color(0xFF92400E),
            ),
          ),
        ),
      ],
    );

    return Positioned(
      left: pos.dx - 44 + _tokenDragDelta.dx,
      top: pos.dy - 17 + _tokenDragDelta.dy,
      width: 88,
      child: widget.canMovePartyToken && widget.onPartyTokenMoved != null
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => setState(() => _tokenDragDelta = Offset.zero),
              onPanUpdate: (details) =>
                  setState(() => _tokenDragDelta += details.delta),
              onPanEnd: (_) {
                final delta = _tokenDragDelta;
                setState(() => _tokenDragDelta = Offset.zero);
                if (delta.distance < 2) return;
                final (newX, newY) = PoiDragHandler.applyScreenDelta(
                  camera: camera,
                  originX: token.x,
                  originY: token.y,
                  screenDelta: delta,
                );
                widget.onPartyTokenMoved!(newX, newY);
              },
              child: Center(child: visual),
            )
          : Center(child: visual),
    );
  }
}

class _RulerAndPingPainter extends CustomPainter {
  final MapCamera camera;
  final (double x, double y)? rulerStart;
  final (double x, double y)? rulerEnd;
  final List<PingMarker> pings;
  final int nowMs;
  final bool isBw;

  const _RulerAndPingPainter({
    required this.camera,
    required this.rulerStart,
    required this.rulerEnd,
    required this.pings,
    required this.nowMs,
    required this.isBw,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1) Cetvel
    if (rulerStart != null) {
      final p1 = camera.latLngToScreenOffset(
        CoordConverter.pixelToLatLng(rulerStart!.$1, rulerStart!.$2),
      );
      final dotColor = isBw ? Colors.black : const Color(0xFF2563EB);
      if (rulerEnd != null) {
        final p2 = camera.latLngToScreenOffset(
          CoordConverter.pixelToLatLng(rulerEnd!.$1, rulerEnd!.$2),
        );
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = Colors.white
            ..strokeWidth = 5.0
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = dotColor
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(p2, 6, Paint()..color = dotColor);
        canvas.drawCircle(
          p2,
          6,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      canvas.drawCircle(p1, 6, Paint()..color = dotColor);
      canvas.drawCircle(
        p1,
        6,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // 2) Animasyonlu 4 sn PING halkaları
    for (final ping in pings) {
      final elapsed = (nowMs - ping.createdAtMs).clamp(0, ping.ttlMs);
      final t = elapsed / ping.ttlMs;
      if (t >= 1.0) continue;

      final center = camera.latLngToScreenOffset(
        CoordConverter.pixelToLatLng(ping.x, ping.y),
      );
      final color = isBw ? Colors.black : Color(ping.colorHex);

      // İki kademeli genişleyen dalga
      for (final offset in [0.0, 0.25]) {
        final wave = (t + offset) % 1.0;
        final radius = 10 + wave * 52;
        final alpha = (1.0 - wave).clamp(0.0, 1.0) * 0.85;
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..color = color.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0 * (1.0 - wave * 0.4),
        );
      }

      canvas.drawCircle(
        center,
        5,
        Paint()..color = color.withValues(alpha: (1.0 - t).clamp(0.0, 1.0)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RulerAndPingPainter oldDelegate) =>
      oldDelegate.isBw != isBw ||
      oldDelegate.rulerStart != rulerStart ||
      oldDelegate.rulerEnd != rulerEnd ||
      oldDelegate.pings.isNotEmpty ||
      pings.isNotEmpty ||
      oldDelegate.camera.zoom != camera.zoom ||
      oldDelegate.camera.center != camera.center ||
      oldDelegate.camera.nonRotatedSize != camera.nonRotatedSize;
}
