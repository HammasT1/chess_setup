import 'package:chess_concept/controllers/game_controller.dart';
import 'package:chess_concept/data/player_data.dart';
import 'package:chess_concept/model/chess_piece.dart';
import 'package:chess_concept/screens/game_screen.dart';
import 'package:chess_concept/widgets/chess_board_3d.dart';
import 'package:chess_concept/widgets/chess_square.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder square(String name) => find.byKey(ValueKey(name));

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
    expect(tester.widget<ChessSquare>(square('e2')).piece, isNull);
    expect(
      tester.widget<ChessSquare>(square('e4')).piece?.type,
      PieceType.pawn,
    );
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
    expect(
      tester.widget<ChessSquare>(square('f3')).piece?.type,
      PieceType.knight,
    );
  });
}
