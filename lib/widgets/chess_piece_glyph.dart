import 'package:flutter/material.dart';
import '../constants.dart';
import '../model/chess_piece.dart';

class ChessPieceGlyph extends StatelessWidget {
  final ChessPiece piece;
  final double size;

  const ChessPieceGlyph({super.key, required this.piece, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Text(
      piece.glyph,
      style: TextStyle(
        fontSize: size,
        color: piece.isWhite ? Colors.white : AppColors.black,
        shadows: [
          Shadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 2,
            offset: const Offset(1, 1),
          ),
        ],
      ),
    );
  }
}
