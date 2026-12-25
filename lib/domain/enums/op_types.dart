/// Event-sourced Op-Log üzerinde desteklenen atomik işlem türleri.
enum MapOpType {
  addPoi,
  deletePoi,
  updatePoi,
  movePoi,
  toggleLooted,
  movePartyToken,
  batchReveal;

  static MapOpType fromName(String? value) => switch (value) {
        'addPoi' || 'ADD_POI' => MapOpType.addPoi,
        'deletePoi' || 'DELETE_POI' => MapOpType.deletePoi,
        'updatePoi' || 'UPDATE_POI' => MapOpType.updatePoi,
        'movePoi' || 'MOVE_POI' => MapOpType.movePoi,
        'toggleLooted' || 'TOGGLE_LOOTED' => MapOpType.toggleLooted,
        'movePartyToken' || 'MOVE_PARTY_TOKEN' => MapOpType.movePartyToken,
        'batchReveal' || 'BATCH_REVEAL' => MapOpType.batchReveal,
        _ => throw ArgumentError('Bilinmeyen MapOpType: $value'),
      };
}
