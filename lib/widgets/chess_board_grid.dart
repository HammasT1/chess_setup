import 'package:flutter/material.dart';
import '../constants.dart';
import '../controllers/game_controller.dart';
import 'chess_piece_layer.dart';
import 'chess_square.dart';

class ChessBoardGrid extends StatelessWidget {
  static const double _framePadding = 8;

  final GameController controller;
  final ValueChanged<String> onSquareTap;
  final double rotationX;
  final double rotationY;

  const ChessBoardGrid({
    super.key,
    required this.controller,
    required this.onSquareTap,
    required this.rotationX,
    required this.rotationY,
  });

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.001)
        ..rotateX(rotationX)
        ..rotateY(rotationY),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 30,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(_framePadding),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.boardFrame,
                          AppColors.boardFrameLight,
                          AppColors.boardFrame,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(8, (row) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(8, (col) {
                            final isLight = (row + col) % 2 == 0;
                            final square =
                                GameController.squares[row * 8 + col];
                            return ChessSquare(
                              key: ValueKey(square),
                              isLight: isLight,
                              isSelected: controller.selectedSquare == square,
                              isLegalTarget: controller.isLegalTarget(square),
                              isCaptureTarget: controller.isCaptureTarget(
                                square,
                              ),
                              onTap: () => onSquareTap(square),
                            );
                          }),
                        );
                      }),
                    ),
                  ),
                  Container(
                    width: 8 * ChessSquare.size + 2 * _framePadding,
                    height: 12,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.boardFrame.withValues(alpha: 0.8),
                          AppColors.boardFrame.withValues(alpha: 0.5),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(6),
                        bottomRight: Radius.circular(6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Outside the rounded clip, so lifted pieces are not cut off.
          Positioned(
            left: _framePadding,
            top: _framePadding,
            width: 8 * ChessSquare.size,
            height: 8 * ChessSquare.size,
            child: ChessPieceLayer(controller: controller),
          ),
        ],
      ),
    );
  }
}
