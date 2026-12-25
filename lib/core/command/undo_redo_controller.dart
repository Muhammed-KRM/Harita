import 'package:demirbogaz_app/core/command/op_log_engine.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';

/// `undo()` denemesi sonucu.
enum UndoOutcome {
  success,
  empty,
  conflictOtherActor,
}

/// Undo / Redo yığınlarını, aktör bazlı çakışma güvenliğini ve istemci iyimser
/// (`optimistic`) `OP_REJECT` geri alma akışını yöneten kontrolcü.
class UndoRedoController {
  final String actorId;
  final int maxHistory;

  WorldState _committedState;
  final List<MapOp> _undoStack = [];
  final List<MapOp> _redoStack = [];

  /// İstemci modunda `OP_COMMIT` bekleyen iyimser işlemler.
  final List<MapOp> _pendingOptimisticOps = [];

  /// İstemci `prepareClientUndo()` / `prepareClientRedo()` eşleşmeleri:
  /// `OP_COMMIT` dönene kadar `_undoStack` / `_redoStack` bozulmaz.
  final Map<String, MapOp> _pendingUndoOriginalByOpId = {};
  final Map<String, MapOp> _pendingRedoOriginalByOpId = {};

  /// Kalıcılık köprüsü: `FileMode.append + flush()` ile JSONL sonuna yazar.
  final Future<void> Function(MapOp op)? onPersistOp;

  /// Durum değiştiğinde UI/Riverpod katmanını bilgilendiren geri çağırma.
  final void Function(WorldState state)? onStateChanged;

  UndoRedoController({
    required WorldState initialState,
    required this.actorId,
    this.maxHistory = MapConstants.maxUndoHistory,
    this.onPersistOp,
    this.onStateChanged,
  }) : _committedState = initialState;

  WorldState get committedState => _committedState;

  /// Onaylanmış durum + varsa iyimser bekleyen işlemler.
  WorldState get state => _pendingOptimisticOps.isEmpty
      ? _committedState
      : OpLogEngine.replay(_committedState, _pendingOptimisticOps);

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  int get undoCount => _undoStack.length;
  int get redoCount => _redoStack.length;
  int get pendingCount => _pendingOptimisticOps.length;
  List<MapOp> get undoHistory => List.unmodifiable(_undoStack);

  /// Yeni baz/uzak durum yüklendiğinde onaylanmış durumu yeniler.
  void replaceCommittedState(WorldState nextState, {bool clearStacks = false}) {
    _committedState = nextState;
    if (clearStacks) {
      _undoStack.clear();
      _redoStack.clear();
      _pendingOptimisticOps.clear();
      _pendingUndoOriginalByOpId.clear();
      _pendingRedoOriginalByOpId.clear();
    }
    onStateChanged?.call(state);
  }

  /// Solo / Host modunda işlemi anında uygular, `undoStack`'e ekler ve JSONL'e yazar.
  Future<void> pushAndExecute(MapOp op) async {
    if (_committedState.appliedOpIds.contains(op.opId)) return;

    _committedState = OpLogEngine.applySingle(_committedState, op);
    _pushUndo(op);
    _redoStack.clear();
    onStateChanged?.call(state);
    await onPersistOp?.call(op);
  }

  /// Ortak odaya bağlı Client modunda işlemi geçici iyimser olarak uygular;
  /// kalıcı dosyaya `confirmPending` (`OP_COMMIT`) gelmeden yazmaz!
  void stageOptimistic(MapOp op) {
    if (state.appliedOpIds.contains(op.opId)) return;
    _pendingOptimisticOps.add(op);
    onStateChanged?.call(state);
  }

  /// Host modunda kesinleşen bir işlemi uygular; aktör Host ise ve ters işlem
  /// değilse `_undoStack`'e ekler, `_redoStack`'i temizler ve kalıcılığa yazar.
  Future<void> recordHostCommittedOp(
    MapOp op, {
    bool preserveGmFields = false,
  }) async {
    if (_committedState.appliedOpIds.contains(op.opId)) return;

    _committedState = OpLogEngine.applySingle(
      _committedState,
      op,
      preserveGmFieldsOnUpdate: preserveGmFields,
    );
    if (op.actorId == actorId && op.inverseOf == null) {
      _pushUndo(op);
      _redoStack.clear();
    }
    onStateChanged?.call(state);
    await onPersistOp?.call(op);
  }

  /// Ortak odaya bağlı Client modunda `undo` işlemini `_committedState` veya
  /// yığınları değiştirmeden hazırlar; ağdan `OP_COMMIT` geldiğinde
  /// [confirmPending] yığını günceller, `OP_REJECT` gelirse [rollbackPending]
  /// yığını dokunulmadan bırakır.
  ({UndoOutcome outcome, MapOp? inverseOp}) prepareClientUndo({
    bool allowOtherActor = false,
  }) {
    if (_undoStack.isEmpty) {
      return (outcome: UndoOutcome.empty, inverseOp: null);
    }

    final lastOp = _undoStack.last;
    if (!allowOtherActor) {
      final currentLastActor = state.lastActorByTargetId[lastOp.targetId];
      if (currentLastActor != null && currentLastActor != actorId) {
        return (outcome: UndoOutcome.conflictOtherActor, inverseOp: null);
      }
    }

    final inverseOp = OpLogEngine.invert(
      lastOp,
      newOpId: IdGenerator.newOpId(),
      actorId: actorId,
    );
    _pendingUndoOriginalByOpId[inverseOp.opId] = lastOp;
    return (outcome: UndoOutcome.success, inverseOp: inverseOp);
  }

  /// Ortak odaya bağlı Client modunda `redo` işlemini `_committedState` veya
  /// yığınları değiştirmeden hazırlar.
  MapOp? prepareClientRedo() {
    if (_redoStack.isEmpty) return null;

    final original = _redoStack.last;
    final reapplied = original.copyWith(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      seq: null,
      inverseOf: null,
    );
    _pendingRedoOriginalByOpId[reapplied.opId] = original;
    return reapplied;
  }

  /// Host'tan `OP_COMMIT` döndüğünde iyimser işlemi onaylar ve JSONL'e yazar.
  Future<void> confirmPending(MapOp committedOp) async {
    _pendingOptimisticOps.removeWhere((p) => p.opId == committedOp.opId);
    final pendingUndoOriginal =
        _pendingUndoOriginalByOpId.remove(committedOp.opId);
    final pendingRedoOriginal =
        _pendingRedoOriginalByOpId.remove(committedOp.opId);

    if (!_committedState.appliedOpIds.contains(committedOp.opId)) {
      _committedState = OpLogEngine.applySingle(_committedState, committedOp);
      if (pendingUndoOriginal != null) {
        _undoStack.removeWhere((op) => op.opId == pendingUndoOriginal.opId);
        _redoStack.add(pendingUndoOriginal);
      } else if (pendingRedoOriginal != null) {
        _redoStack.removeWhere((op) => op.opId == pendingRedoOriginal.opId);
        _pushUndo(committedOp);
      } else if (committedOp.actorId == actorId &&
          committedOp.inverseOf == null) {
        _pushUndo(committedOp);
        _redoStack.clear();
      }
    }
    onStateChanged?.call(state);
    await onPersistOp?.call(committedOp);
  }

  /// Host `OP_REJECT` döndüğünde iyimser durumu anında geri alır.
  bool rollbackPending(String opId) {
    _pendingUndoOriginalByOpId.remove(opId);
    _pendingRedoOriginalByOpId.remove(opId);
    final beforeLen = _pendingOptimisticOps.length;
    _pendingOptimisticOps.removeWhere((p) => p.opId == opId);
    final removed = _pendingOptimisticOps.length != beforeLen;
    if (removed) {
      onStateChanged?.call(state);
    }
    return removed;
  }

  /// Ağdan gelen uzak bir işlemi uygular (`seq` ile) ve yerel dosyaya yazar.
  Future<void> applyRemoteOp(MapOp op, int seq) async {
    final withSeq = op.copyWith(seq: seq);
    _pendingOptimisticOps.removeWhere((p) => p.opId == withSeq.opId);
    if (_committedState.appliedOpIds.contains(withSeq.opId)) return;

    _committedState = OpLogEngine.applySingle(_committedState, withSeq);
    onStateChanged?.call(state);
    await onPersistOp?.call(withSeq);
  }

  /// Son işlemi aktör-güvenli biçimde geri alır (`inverseOf` ile append-only).
  ///
  /// [allowOtherActor] `false` iken başka bir oyuncunun üzerinde daha yeni
  /// değişiklik yaptığı bir pini sessizce ezmez, [UndoOutcome.conflictOtherActor]
  /// döndürür.
  Future<({UndoOutcome outcome, MapOp? inverseOp})> undo({
    bool allowOtherActor = false,
  }) async {
    if (_undoStack.isEmpty) {
      return (outcome: UndoOutcome.empty, inverseOp: null);
    }

    final lastOp = _undoStack.last;
    if (!allowOtherActor) {
      final currentLastActor = _committedState.lastActorByTargetId[lastOp.targetId];
      if (currentLastActor != null && currentLastActor != actorId) {
        return (outcome: UndoOutcome.conflictOtherActor, inverseOp: null);
      }
    }

    _undoStack.removeLast();
    final inverseOp = OpLogEngine.invert(
      lastOp,
      newOpId: IdGenerator.newOpId(),
      actorId: actorId,
    );
    _committedState = OpLogEngine.applySingle(_committedState, inverseOp);
    _redoStack.add(lastOp);
    onStateChanged?.call(state);
    await onPersistOp?.call(inverseOp);
    return (outcome: UndoOutcome.success, inverseOp: inverseOp);
  }

  /// Geri alınan son işlemi yeni `opId` ile yeniden uygular (append-only).
  Future<MapOp?> redo() async {
    if (_redoStack.isEmpty) return null;

    final original = _redoStack.removeLast();
    final reapplied = original.copyWith(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      seq: null,
      inverseOf: null,
    );
    _committedState = OpLogEngine.applySingle(_committedState, reapplied);
    _pushUndo(reapplied);
    onStateChanged?.call(state);
    await onPersistOp?.call(reapplied);
    return reapplied;
  }

  void clearHistory() {
    _undoStack.clear();
    _redoStack.clear();
    _pendingOptimisticOps.clear();
    _pendingUndoOriginalByOpId.clear();
    _pendingRedoOriginalByOpId.clear();
    onStateChanged?.call(state);
  }

  void _pushUndo(MapOp op) {
    _undoStack.add(op);
    if (_undoStack.length > maxHistory) {
      _undoStack.removeAt(0);
    }
  }
}
