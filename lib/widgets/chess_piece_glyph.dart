import 'package:flutter/material.dart';
import '../constants.dart';
import '../model/chess_piece.dart';

/// Draws a piece with the bundled chess font, so it looks the same on every
/// platform and never falls back to a colour emoji.
class ChessPieceGlyph extends StatelessWidget {
  final ChessPiece piece;
  final double size;

  const ChessPieceGlyph({super.key, required this.piece, this.size = 26});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'ChessPieces',
      fontSize: size,
      fontWeight: FontWeight.normal,
      height: 1,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final shadows = [
      Shadow(
        color: Colors.black.withValues(alpha: 0.3),
        blurRadius: 2,
        offset: const Offset(1, 1),
      ),
    ];

    return Stack(
      alignment: Alignment.center,
      children: [
        // A dark outline keeps white pieces readable on light squares.
        if (piece.isWhite)
          ExcludeSemantics(
            child: Text(
              piece.type.glyph,
              textScaler: TextScaler.noScaling,
              style: style.copyWith(
                shadows: shadows,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size * 0.1
                  ..strokeJoin = StrokeJoin.round
                  ..color = AppColors.black,
              ),
            ),
          ),
        Text(
          piece.type.glyph,
          textScaler: TextScaler.noScaling,
          style: style.copyWith(
            color: piece.isWhite ? Colors.white : AppColors.black,
            shadows: piece.isWhite ? null : shadows,
          ),
        ),
      ],
    );
  }
}
