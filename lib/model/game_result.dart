enum GameEndReason {
  checkmate('by checkmate'),
  timeout('on time'),
  stalemate('by stalemate'),
  insufficientMaterial('by insufficient material'),
  threefoldRepetition('by threefold repetition'),
  fiftyMoveRule('by the fifty-move rule'),
  timeoutWithoutMatingMaterial('out of time, but no mating material');

  const GameEndReason(this.description);

  final String description;
}

class GameResult {
  /// Whether White won, or null for a draw.
  final bool? whiteWon;
  final GameEndReason reason;

  const GameResult.win({required bool byWhite, required this.reason})
    : whiteWon = byWhite;

  const GameResult.draw(this.reason) : whiteWon = null;

  bool get isDraw => whiteWon == null;
}
