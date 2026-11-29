enum PieceType {
  king('k', '♔', '♚'),
  queen('q', '♕', '♛'),
  rook('r', '♖', '♜'),
  bishop('b', '♗', '♝'),
  knight('n', '♘', '♞'),
  pawn('p', '♙', '♟');

  const PieceType(this.code, this.whiteGlyph, this.blackGlyph);

  /// Lowercase letter used for this piece in FEN.
  final String code;
  final String whiteGlyph;
  final String blackGlyph;

  static PieceType fromCode(String code) =>
      values.firstWhere((type) => type.code == code);
}

class ChessPiece {
  final PieceType type;
  final bool isWhite;

  const ChessPiece(this.type, {required this.isWhite});

  String get glyph => isWhite ? type.whiteGlyph : type.blackGlyph;
}
