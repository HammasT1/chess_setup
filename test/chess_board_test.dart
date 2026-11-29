import 'package:chess_concept/controllers/game_controller.dart';
import 'package:chess_concept/data/player_data.dart';
import 'package:chess_concept/model/chess_piece.dart';
import 'package:chess_concept/screens/game_screen.dart';
import 'package:chess_concept/widgets/chess_board_3d.dart';
import 'package:chess_concept/widgets/check_pulse.dart';
import 'package:chess_concept/widgets/chess_piece_glyph.dart';
import 'package:chess_concept/widgets/chess_piece_layer.dart';
import 'package:chess_concept/widgets/chess_square.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder square(String name) => find.byKey(ValueKey(name));

Finder pieceOn(String name) => find.descendant(
  of: find.byKey(ValueKey('piece-$name')),
  matching: find.byType(ChessPieceGlyph),
);

ChessPiece glyphOn(WidgetTester tester, String name) =>
    tester.widget<ChessPieceGlyph>(pieceOn(name)).piece;

/// Where a piece is drawn in the board's own plane, ignoring the tilt.
Offset drawnAt(WidgetTester tester, String name) {
  final glyph = tester.renderObject<RenderBox>(pieceOn(name));
  final layer = tester.renderObject<RenderBox>(find.byType(ChessPieceLayer));
  final transform = glyph.getTransformTo(layer);
  return MatrixUtils.transformPoint(transform, glyph.size.center(Offset.zero));
}

/// Pieces are drawn larger the higher they are lifted.
double scaleOf(WidgetTester tester, String name) {
  final glyph = tester.renderObject<RenderBox>(pieceOn(name));
  final layer = tester.renderObject<RenderBox>(find.byType(ChessPieceLayer));
  return glyph.getTransformTo(layer).entry(0, 0);
}

Offset centreOf(String name) => Offset(
  ('abcdefgh'.indexOf(name[0]) + 0.5) * ChessSquare.size,
  (8 - int.parse(name[1]) + 0.5) * ChessSquare.size,
);

void main() {
  Future<GameController> pumpBoard(WidgetTester tester, {String? fen}) async {
    final game = GameController(fen: fen);
    addTearDown(game.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: ChessBoard3D(controller: game)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return game;
  }

  testWidgets('every square is tappable across the tilted board', (
    tester,
  ) async {
    await pumpBoard(tester);
    final missed = <String>[];
    for (final file in 'abcdefgh'.split('')) {
      for (var rank = 1; rank <= 8; rank++) {
        final name = '$file$rank';
        final box = tester.renderObject<RenderBox>(square(name));
        // Near each corner, to include the edges that perspective widens.
        for (final local in const [
          Offset(1, 1),
          Offset(35, 1),
          Offset(1, 35),
          Offset(35, 35),
        ]) {
          final hits = tester.hitTestOnBinding(box.localToGlobal(local));
          if (!hits.path.any((entry) => entry.target == box)) {
            missed.add('$name $local');
          }
        }
      }
    }
    expect(missed, isEmpty, reason: 'these points missed their square');
  });

  testWidgets('tapping a piece then a target plays the move', (tester) async {
    final game = await pumpBoard(tester);
    await tester.tap(square('e2'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChessSquare>(square('e2')).isSelected, isTrue);
    expect(tester.widget<ChessSquare>(square('e4')).isLegalTarget, isTrue);

    await tester.tap(square('e4'));
    await tester.pumpAndSettle();
    expect(pieceOn('e2'), findsNothing);
    expect(glyphOn(tester, 'e4').type, PieceType.pawn);
    expect(game.isWhiteTurn, isFalse);
  });

  testWidgets('the promotion picker can be dismissed or completed', (
    tester,
  ) async {
    final game = await pumpBoard(tester, fen: '7k/P7/8/8/8/8/8/K7 w - - 0 1');
    await tester.tap(square('a7'));
    await tester.pumpAndSettle();
    await tester.tap(square('a8'));
    await tester.pumpAndSettle();
    expect(find.text('Promote pawn'), findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Promote pawn'), findsNothing);
    expect(game.promotionSquare, isNull);

    await tester.tap(square('a8'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey(PieceType.knight)));
    await tester.pumpAndSettle();
    expect(game.pieceAt('a8')?.type, PieceType.knight);
  });

  testWidgets('dragging tilts without moving, never flips and springs back', (
    tester,
  ) async {
    final game = await pumpBoard(tester);
    final board = tester.state<ChessBoard3DState>(find.byType(ChessBoard3D));
    final gesture = await tester.startGesture(tester.getCenter(square('e2')));
    await gesture.moveBy(const Offset(50, 0));
    await gesture.moveBy(const Offset(600, 0));
    await tester.pump();
    expect(board.rotationY, 1.2);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(board.rotationY, 0);
    expect(game.selectedSquare, isNull);
  });

  testWidgets('a move can be played on the game screen at phone size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: GameScreen(opponent: PlayerData.friends.first)),
    );
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(square('g1'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(square('f3'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(glyphOn(tester, 'f3').type, PieceType.knight);
  });

  group('move animation', () {
    const halfway = Duration(milliseconds: 225);

    Future<void> startMove(WidgetTester tester, String from, String to) async {
      await tester.tap(square(from));
      await tester.pump();
      await tester.tap(square(to));
      await tester.pump();
    }

    testWidgets('a piece slides and lifts, then lands', (tester) async {
      await pumpBoard(tester);
      await startMove(tester, 'e2', 'e4');
      expect(drawnAt(tester, 'e4'), offsetMoreOrLessEquals(centreOf('e2')));

      await tester.pump(halfway);
      expect(
        drawnAt(tester, 'e4'),
        offsetMoreOrLessEquals(
          centreOf('e3') - const Offset(0, 16),
          epsilon: 2,
        ),
      );
      expect(scaleOf(tester, 'e4'), closeTo(1.24, 0.01));

      await tester.pumpAndSettle();
      expect(drawnAt(tester, 'e4'), offsetMoreOrLessEquals(centreOf('e4')));
      expect(scaleOf(tester, 'e4'), closeTo(1, 0.001));
    });

    testWidgets('a captured piece shrinks and fades on landing', (
      tester,
    ) async {
      await pumpBoard(tester, fen: '7k/8/8/3p4/4P3/8/8/K7 w - - 0 1');
      await startMove(tester, 'e4', 'd5');
      final captured = find.byKey(const ValueKey('captured-piece'));
      double opacity() => tester
          .widget<FadeTransition>(
            find.descendant(
              of: captured,
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value;
      double scale() => tester
          .widget<ScaleTransition>(
            find.descendant(
              of: captured,
              matching: find.byType(ScaleTransition),
            ),
          )
          .scale
          .value;

      expect((opacity(), scale()), (1, 1));
      await tester.pump(const Duration(milliseconds: 340));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(scale(), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect((opacity(), scale()), (0, 0));
    });

    testWidgets('castling moves both pieces, with the rook higher', (
      tester,
    ) async {
      await pumpBoard(tester, fen: '4k3/8/8/8/8/8/8/R3K3 w Q - 0 1');
      await startMove(tester, 'e1', 'c1');
      expect(drawnAt(tester, 'd1'), offsetMoreOrLessEquals(centreOf('a1')));
      await tester.pump(halfway);
      expect(scaleOf(tester, 'd1'), greaterThan(scaleOf(tester, 'c1')));
      await tester.pumpAndSettle();
      expect(drawnAt(tester, 'c1'), offsetMoreOrLessEquals(centreOf('c1')));
      expect(drawnAt(tester, 'd1'), offsetMoreOrLessEquals(centreOf('d1')));
    });

    testWidgets('a promoting pawn changes when it lands', (tester) async {
      final game = await pumpBoard(tester, fen: '8/P6k/8/8/8/8/8/K7 w - - 0 1');
      game
        ..tapSquare('a7')
        ..tapSquare('a8')
        ..promote(PieceType.queen);
      await tester.pump();
      await tester.pump(halfway);
      expect(glyphOn(tester, 'a8').type, PieceType.pawn);
      await tester.pumpAndSettle();
      expect(glyphOn(tester, 'a8').type, PieceType.queen);
    });

    testWidgets('a new move can start before the last one lands', (
      tester,
    ) async {
      await pumpBoard(tester);
      await startMove(tester, 'e2', 'e4');
      await tester.pump(const Duration(milliseconds: 100));
      await startMove(tester, 'e7', 'e5');
      expect(drawnAt(tester, 'e4'), offsetMoreOrLessEquals(centreOf('e4')));
      await tester.pumpAndSettle();
      expect(drawnAt(tester, 'e5'), offsetMoreOrLessEquals(centreOf('e5')));
    });
  });

  group('check pulse', () {
    const fen = '4k3/8/8/8/8/8/8/K6R w - - 0 1';
    double opacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(CheckPulse),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;

    testWidgets('pulses on the checked king and stops when it escapes', (
      tester,
    ) async {
      final game = await pumpBoard(tester, fen: fen);
      expect(find.byType(CheckPulse), findsNothing);

      game
        ..tapSquare('h1')
        ..tapSquare('h8');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('check-e8')), findsOneWidget);
      final before = opacity(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(opacity(tester), isNot(closeTo(before, 0.01)));

      game
        ..tapSquare('e8')
        ..tapSquare('e7');
      await tester.pumpAndSettle();
      expect(find.byType(CheckPulse), findsNothing);
    });

    testWidgets('stays still when reduced motion is on', (tester) async {
      final game = GameController(fen: fen)
        ..tapSquare('h1')
        ..tapSquare('h8');
      addTearDown(game.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: ChessBoard3D(controller: game),
        ),
      );
      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
    });
  });

  testWidgets('running out of time closes the promotion picker', (
    tester,
  ) async {
    final game = GameController(
      fen: '7k/P7/8/8/8/8/7p/K7 w - - 0 1',
      timePerSide: const Duration(seconds: 10),
    );
    addTearDown(game.dispose);
    await tester.pumpWidget(MaterialApp(home: ChessBoard3D(controller: game)));
    await tester.pumpAndSettle();
    game.start();
    await tester.tap(square('a7'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(square('a8'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Promote pawn'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Promote pawn'), findsNothing);
    expect(game.result?.whiteWon, isFalse);
    expect(game.pieceAt('a7')?.type, PieceType.pawn);
    expect(game.pieceAt('a8'), isNull);
  });

  group('game result', () {
    final opponent = PlayerData.friends.first;

    Future<void> openGame(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GameScreen(opponent: opponent),
                ),
              ),
              child: const Text('Open game'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open game'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
    }

    Future<void> playFoolsMate(WidgetTester tester) async {
      for (final name in ['f2', 'f3', 'e7', 'e5', 'g2', 'g4', 'd8', 'h4']) {
        await tester.tap(square(name));
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    testWidgets('appears after checkmate, and Rematch starts a new game', (
      tester,
    ) async {
      await openGame(tester);
      await playFoolsMate(tester);
      expect(find.text('Rematch'), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('${opponent.name} wins'), findsOneWidget);
      expect(find.text('by checkmate'), findsOneWidget);

      await tester.tap(find.text('Rematch'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Rematch'), findsNothing);
      expect(pieceOn('h4'), findsNothing);
      expect(glyphOn(tester, 'd8').type, PieceType.queen);
      expect(find.byType(CheckPulse), findsNothing);

      await playFoolsMate(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('by checkmate'), findsOneWidget);
    });

    testWidgets('appears on timeout, and Home leaves the game', (tester) async {
      await openGame(tester);
      await tester.pump(const Duration(seconds: 300));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('on time'), findsOneWidget);
      expect(find.text('0:00'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsNothing);
      expect(find.text('Open game'), findsOneWidget);
    });
  });
}
