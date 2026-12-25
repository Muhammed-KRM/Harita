import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';

/// Kalıcı, sürüklenebilir ekip/parti piyonu ("Geçen oturum buradaydık").
class PartyTokenModel {
  final double x;
  final double y;
  final String label;
  final String cell;
  final int updatedAt;

  const PartyTokenModel({
    required this.x,
    required this.y,
    this.label = 'Ekip',
    required this.cell,
    this.updatedAt = 0,
  });

  factory PartyTokenModel.initial() => PartyTokenModel(
        x: MapConstants.defaultPartyTokenX,
        y: MapConstants.defaultPartyTokenY,
        label: 'Ekip',
        cell: CoordConverter.pixelToCell(
          MapConstants.defaultPartyTokenX,
          MapConstants.defaultPartyTokenY,
        ),
      );

  PartyTokenModel copyWith({
    double? x,
    double? y,
    String? label,
    String? cell,
    int? updatedAt,
  }) {
    final nextX = x ?? this.x;
    final nextY = y ?? this.y;
    return PartyTokenModel(
      x: nextX,
      y: nextY,
      label: label ?? this.label,
      cell: cell ??
          ((x != null || y != null)
              ? CoordConverter.pixelToCell(nextX, nextY)
              : this.cell),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'label': label,
        'cell': cell,
        'updatedAt': updatedAt,
      };

  factory PartyTokenModel.fromJson(Map<String, dynamic> json) {
    final x = (json['x'] as num?)?.toDouble() ?? MapConstants.defaultPartyTokenX;
    final y = (json['y'] as num?)?.toDouble() ?? MapConstants.defaultPartyTokenY;
    return PartyTokenModel(
      x: x,
      y: y,
      label: json['label'] as String? ?? 'Ekip',
      cell: (json['cell'] as String?) ?? CoordConverter.pixelToCell(x, y),
      updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }
}
