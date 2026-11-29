import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../controllers/game_controller.dart';
import '../data/player_data.dart';
import '../model/game_result.dart';
import '../model/player.dart';
import '../widgets/chess_board_3d.dart';
import '../widgets/chess_clock_display.dart';
import '../widgets/game_result_overlay.dart';
import '../widgets/game_top_bar.dart';

class GameScreen extends StatefulWidget {
  final Player opponent;

  const GameScreen({super.key, required this.opponent});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final GameController _gameController = GameController();
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Leaves time to see the final move before the result covers the board.
  static const Duration _resultDelay = Duration(milliseconds: 1200);

  GameResult? _shownResult;
  Timer? _resultTimer;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _gameController
      ..addListener(_onGameChanged)
      ..start();
  }

  @override
  void dispose() {
    _resultTimer?.cancel();
    _gameController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _onGameChanged() {
    final result = _gameController.result;
    _resultTimer?.cancel();
    if (result == null) {
      if (_shownResult != null) setState(() => _shownResult = null);
      return;
    }
    _resultTimer = Timer(
      _resultDelay,
      () => setState(() => _shownResult = result),
    );
  }

  void _goHome() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final result = _shownResult;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppColors.darkBgGradient),
            child: SafeArea(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    GameTopBar(onBack: _goHome),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundImage: AssetImage(widget.opponent.avatar),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.opponent.name,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(widget.opponent.flag),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.opponent.country,
                                    style: GoogleFonts.poppins(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Spacer(),
                          ChessClockDisplay(
                            clock: _gameController.clock,
                            isWhite: false,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: ChessBoard3D(controller: _gameController),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          ChessClockDisplay(
                            clock: _gameController.clock,
                            isWhite: true,
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                PlayerData.currentUser.name,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(PlayerData.currentUser.flag),
                                  const SizedBox(width: 4),
                                  Text(
                                    PlayerData.currentUser.country,
                                    style: GoogleFonts.poppins(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          CircleAvatar(
                            radius: 20,
                            backgroundImage: AssetImage(
                              PlayerData.currentUser.avatar,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            // Stops the buttons being tapped again while the overlay fades out.
            child: IgnorePointer(
              ignoring: result == null,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: result == null
                    ? const SizedBox.shrink()
                    : GameResultOverlay(
                        result: result,
                        white: PlayerData.currentUser,
                        black: widget.opponent,
                        onRematch: _gameController.restart,
                        onHome: _goHome,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
