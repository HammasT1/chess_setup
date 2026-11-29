enum PieceType {
  king('k', '♚'),
  queen('q', '♛'),
  rook('r', '♜'),
  bishop('b', '♝'),
  knight('n', '♞'),
  pawn('p', '♟');

  const PieceType(this.code, this.glyph);

  /// Lowercase letter used for this piece in FEN.
  final String code;

  /// The solid symbol, shared by both sides and coloured when drawn.
  final String glyph;

  static PieceType fromCode(String code) =>
      values.firstWhere((type) => type.code == code);
}

class ChessPiece {
  final PieceType type;
  final bool isWhite;

  const ChessPiece(this.type, {required this.isWhite});
}
