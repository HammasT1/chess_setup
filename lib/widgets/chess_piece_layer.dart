import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants.dart';
import '../controllers/game_controller.dart';
import '../model/board_move.dart';
import '../model/chess_piece.dart';
import 'check_pulse.dart';
import 'chess_piece_glyph.dart';
import 'chess_square.dart';

/// Draws the pieces above the squares and animates each new move.
///
/// The game state updates at once and only the drawing catches up, so a quick
/// next move is never blocked by an animation.
class ChessPieceLayer extends StatefulWidget {
  final GameController controller;

  const ChessPieceLayer({super.key, required this.controller});

  @override
  State<ChessPieceLayer> createState() => _ChessPieceLayerState();
}

class _ChessPieceLayerState extends State<ChessPieceLayer>
    with SingleTickerProviderStateMixin {
  // At rest the far edge of the board tilts towards the viewer, so moving a
  // piece along the real z axis would make it look like it drops. Lifting it
  // up the board and enlarging it above its shadow reads as a jump instead.
  static const double _moveLift = 16;
  static const double _scalePerLift = 0.015;

  // When castling, the rook jumps over a king that stays close to the board.
  static const double _castlingKingLift = 3;

  late final AnimationController _moveController;
  late final CurvedAnimation _travel;

  // The second half of a move, when the piece reaches its target.
  late final CurvedAnimation _landing;
  BoardMove? _shownMove;

  @override
  void initState() {
    super.initState();
    _shownMove = widget.controller.lastMove;
    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
      value: 1,
    );
    _travel = CurvedAnimation(
      parent: _moveController,
      curve: Curves.easeInOutCubic,
    );
    _landing = CurvedAnimation(
      parent: _moveController,
      curve: const Interval(0.5, 1),
    );
  }

  @override
  void didUpdateWidget(ChessPieceLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final move = widget.controller.lastMove;
    if (identical(move, _shownMove)) return;
    _shownMove = move;
    if (move == null) {
      _moveController.value = 1;
    } else {
      _moveController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    _landing.dispose();
    _moveController.dispose();
    super.dispose();
  }

  Offset _offsetOf(String square) => Offset(
    (square.codeUnitAt(0) - 'a'.codeUnitAt(0)) * ChessSquare.size,
    (8 - int.parse(square[1])) * ChessSquare.size,
  );

  Widget _onSquare(String square, {required Key key, required Widget child}) {
    final offset = _offsetOf(square);
    return Positioned(
      key: key,
      left: offset.dx,
      top: offset.dy,
      width: ChessSquare.size,
      height: ChessSquare.size,
      child: Center(child: child),
    );
  }

  Widget _movingPiece({
    required String from,
    required String to,
    required ChessPiece piece,
    required ChessPiece landedPiece,
    double lift = _moveLift,
  }) {
    final start = _offsetOf(from) - _offsetOf(to);
    return _onSquare(
      to,
      key: ValueKey('piece-$to'),
      child: AnimatedBuilder(
        animation: _travel,
        builder: (context, _) {
          final height = math.sin(math.pi * _travel.value);
          final raised = lift * height;
          final offset = start * (1 - _travel.value);
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Stays on the board, which makes the lift readable.
              Transform.translate(
                offset: offset,
                child: _GroundShadow(opacity: height * 0.6),
              ),
              Transform.translate(
                offset: offset.translate(0, -raised),
                child: Transform.scale(
                  scale: 1 + raised * _scalePerLift,
                  child: ChessPieceGlyph(
                    piece: _travel.isCompleted ? landedPiece : piece,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.controller;
    final move = game.lastMove;
    final checkedKing = game.checkedKingSquare;
    final captured = move?.captured;
    final capturedSquare = move?.capturedSquare;
    final rookFrom = move?.rookFrom;
    final rookTo = move?.rookTo;
    final isCastling = rookFrom != null && rookTo != null;

    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (checkedKing != null)
            _onSquare(
              checkedKing,
              key: ValueKey('check-$checkedKing'),
              child: FadeTransition(
                opacity: _landing,
                child: const CheckPulse(),
              ),
            ),
          for (final square in GameController.squares)
            if (square != move?.to && square != rookTo)
              if (game.pieceAt(square) case final piece?)
                _onSquare(
                  square,
                  key: ValueKey('piece-$square'),
                  child: ChessPieceGlyph(piece: piece),
                ),
          if (captured != null && capturedSquare != null)
            _onSquare(
              capturedSquare,
              key: const ValueKey('captured-piece'),
              child: FadeTransition(
                opacity: ReverseAnimation(_landing),
                child: ScaleTransition(
                  scale: ReverseAnimation(_landing),
                  child: ChessPieceGlyph(piece: captured),
                ),
              ),
            ),
          // Moving pieces come last so they pass over the others.
          if (move != null)
            _movingPiece(
              from: move.from,
              to: move.to,
              piece: move.piece,
              landedPiece: game.pieceAt(move.to) ?? move.piece,
              lift: isCastling ? _castlingKingLift : _moveLift,
            ),
          if (isCastling)
            if (game.pieceAt(rookTo) case final rook?)
              _movingPiece(
                from: rookFrom,
                to: rookTo,
                piece: rook,
                landedPiece: rook,
              ),
        ],
      ),
    );
  }
}

class _GroundShadow extends StatelessWidget {
  final double opacity;

  const _GroundShadow({required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.black.withValues(alpha: opacity),
            AppColors.black.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
