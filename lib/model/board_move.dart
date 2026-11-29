import 'chess_piece.dart';

/// A played move, with everything the board needs to animate it.
class BoardMove {
  final String from;
  final String to;

  /// The piece as it left [from], so a promoting piece is still a pawn.
  final ChessPiece piece;

  final ChessPiece? captured;

  /// Differs from [to] only for en passant. Null when nothing was captured.
  final String? capturedSquare;

  /// The rook's squares when castling, otherwise null.
  final String? rookFrom;
  final String? rookTo;

  const BoardMove({
    required this.from,
    required this.to,
    required this.piece,
    this.captured,
    this.capturedSquare,
    this.rookFrom,
    this.rookTo,
  });
}
