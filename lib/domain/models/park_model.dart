/// Şehir içi tarım parkı etiketi (8 park).
class AgriculturalParkModel {
  final String name;
  final double x;
  final double y;
  final String cell;

  const AgriculturalParkModel({
    required this.name,
    required this.x,
    required this.y,
    required this.cell,
  });

  factory AgriculturalParkModel.fromJson(Map<String, dynamic> json) {
    return AgriculturalParkModel(
      name: json['name'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      cell: json['cell'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'x': x,
        'y': y,
        'cell': cell,
      };
}

/// Coğrafi su, orman, yarımada, ada, körfez, göl ve boğaz etiketi (`geo_labels`).
class GeoLabelModel {
  final String name;
  final String kind;
  final double x;
  final double y;
  final double angle;
  final int sizeTier;

  const GeoLabelModel({
    required this.name,
    required this.kind,
    required this.x,
    required this.y,
    required this.angle,
    required this.sizeTier,
  });

  factory GeoLabelModel.fromJson(Map<String, dynamic> json) {
    return GeoLabelModel(
      name: json['name'] as String,
      kind: json['kind'] as String? ?? 'label',
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      angle: (json['angle'] as num?)?.toDouble() ?? 0.0,
      sizeTier: (json['size_tier'] ?? json['sizeTier'] ?? 2) as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'kind': kind,
        'x': x,
        'y': y,
        'angle': angle,
        'size_tier': sizeTier,
      };
}

/// 5×5 baskı atlası paftasının (`A1`..`E5`) piksel sınırları.
class GridCellBounds {
  final String cell;
  final int row;
  final int col;
  final double minX;
  final double minY;
  final double maxX;
  final double maxY;

  const GridCellBounds({
    required this.cell,
    required this.row,
    required this.col,
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });

  bool contains(double x, double y) =>
      x >= minX && x <= maxX && y >= minY && y <= maxY;
}
