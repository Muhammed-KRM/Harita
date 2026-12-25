/// Bir metro hattı segmenti (yüzey veya su altı tünel ayrımıyla).
class MetroSegment {
  final List<(double x, double y)> points;
  final bool isTunnel;

  const MetroSegment({
    required this.points,
    this.isTunnel = false,
  });
}

/// Metro hattı modeli (`M1`..`M5`).
class MetroLineModel {
  final String id;
  final String name;
  final int colorHex;
  final List<(double x, double y)> points;
  final List<MetroSegment> segments;
  final bool isLoop;

  const MetroLineModel({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.points,
    this.segments = const [],
    this.isLoop = false,
  });
}

/// Metro istasyonu modeli (30 istasyon).
class MetroStationModel {
  final String name;
  final List<String> lines;
  final bool isHub;
  final double x;
  final double y;
  final String cell;

  const MetroStationModel({
    required this.name,
    required this.lines,
    required this.isHub,
    required this.x,
    required this.y,
    required this.cell,
  });

  factory MetroStationModel.fromJson(Map<String, dynamic> json) {
    return MetroStationModel(
      name: json['name'] as String,
      lines: (json['lines'] as List).map((e) => e as String).toList(),
      isHub: json['hub'] as bool? ?? false,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      cell: json['cell'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'lines': lines,
        'hub': isHub,
        'x': x,
        'y': y,
        'cell': cell,
      };
}
