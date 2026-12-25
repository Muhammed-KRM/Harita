import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';

/// Kampanya veya oda kapsamı için diskten (veya web belleğinden) okunan snapshot + ops paketi.
class StoredScopeData {
  final WorldState? snapshot;
  final List<MapOp> ops;

  const StoredScopeData({
    this.snapshot,
    this.ops = const [],
  });
}

String sanitizeStorageId(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  return cleaned.isEmpty ? 'default' : cleaned;
}
