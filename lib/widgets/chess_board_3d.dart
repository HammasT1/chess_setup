import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/game_controller.dart';
import 'chess_board_grid.dart';
import 'promotion_picker.dart';

class ChessBoard3D extends StatefulWidget {
  final GameController controller;

  const ChessBoard3D({super.key, required this.controller});

  @override
  State<ChessBoard3D> createState() => ChessBoard3DState();
}

class ChessBoard3DState extends State<ChessBoard3D>
    with TickerProviderStateMixin {
  double rotationX = 0.55;
  double rotationY = 0.0;
  late AnimationController entranceController;
  late Animation<double> entranceAnimation;

  // Eases the board back to its resting tilt once a drag ends, so the
  // 3D tilt feels alive and springy rather than freezing where it's dropped.
  late AnimationController _settleController;
  Animation<double>? _settleRotationX;
  Animation<double>? _settleRotationY;
  static const double _restRotationX = 0.55;
  static const double _restRotationY = 0.0;

  // Below 90 degrees, so the board never flips over and mirrors its squares.
  static const double _maxRotation = 1.2;

  @override
  void initState() {
    super.initState();
    entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    entranceAnimation = CurvedAnimation(
      parent: entranceController,
      curve: Curves.easeOutBack,
    );
    entranceController.forward();

    _settleController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 650),
        )..addListener(() {
          if (_settleRotationX != null && _settleRotationY != null) {
            setState(() {
              rotationX = _settleRotationX!.value;
              rotationY = _settleRotationY!.value;
            });
          }
        });
  }

  @override
  void dispose() {
    entranceController.dispose();
    _settleController.dispose();
    super.dispose();
  }

  Future<void> _onSquareTap(String square) async {
    final controller = widget.controller;
    if (!controller.tapSquare(square)) return;
    HapticFeedback.selectionClick();
    if (controller.promotionSquare == null) return;

    final choice = await showPromotionPicker(
      context,
      isWhite: controller.isWhiteTurn,
    );
    if (!mounted) return;
    if (choice == null) {
      controller.cancelPromotion();
    } else {
      controller.promote(choice);
    }
  }

  void _settleBoard() {
    // A tap on a square also cancels the pan, usually with the board at rest.
    if (rotationX == _restRotationX && rotationY == _restRotationY) return;

    _settleRotationX = Tween<double>(begin: rotationX, end: _restRotationX)
        .animate(
          CurvedAnimation(
            parent: _settleController,
            curve: Curves.easeOutCubic,
          ),
        );
    _settleRotationY = Tween<double>(begin: rotationY, end: _restRotationY)
        .animate(
          CurvedAnimation(
            parent: _settleController,
            curve: Curves.easeOutCubic,
          ),
        );
    _settleController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: entranceController,
      builder: (context, child) {
        return Opacity(
          opacity: entranceAnimation.value.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.5 + (entranceAnimation.value * 0.5),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            rotationY += details.delta.dx * 0.008;
            rotationX -= details.delta.dy * 0.008;
            rotationX = rotationX.clamp(-_maxRotation, _maxRotation);
            rotationY = rotationY.clamp(-_maxRotation, _maxRotation);
          });
        },
        onPanEnd: (_) => _settleBoard(),
        onPanCancel: _settleBoard,
        // Perspective draws the near edge wider than the board's layout box.
        // Center fills the available space so taps there still register.
        child: Center(
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) => ChessBoardGrid(
              controller: widget.controller,
              onSquareTap: _onSquareTap,
              rotationX: rotationX,
              rotationY: rotationY,
            ),
          ),
        ),
      ),
    );
  }
}
