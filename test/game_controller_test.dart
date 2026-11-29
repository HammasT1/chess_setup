import 'package:chess/chess.dart' as chess;
import 'package:chess_concept/controllers/game_controller.dart';
import 'package:chess_concept/model/chess_piece.dart';
import 'package:flutter_test/flutter_test.dart';

Set<String> targetsOf(GameController game) => {
  for (final file in 'abcdefgh'.split(''))
    for (var rank = 1; rank <= 8; rank++)
      if (game.isLegalTarget('$file$rank')) '$file$rank',
};

void play(GameController game, List<String> squares) {
  for (final square in squares) {
    expect(game.tapSquare(square), isTrue, reason: 'tap on $square');
  }
}

void main() {
  group('rules package perft', () {
    test('matches known counts from the starting position', () {
      expect(chess.Chess().perft(3), 8902);
    });

    test('matches known counts with castling, pins and en passant', () {
      final game = chess.Chess.fromFEN(
        'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
      );
      expect(game.perft(1), 48);
      expect(game.perft(2), 2039);
      expect(game.perft(3), 97862);
    });

    test('matches known counts with promotions', () {
      final game = chess.Chess.fromFEN(
        'r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1',
      );
      expect(game.perft(3), 9467);
    });
  });

  group('selection', () {
    test('shows legal moves, switches piece and deselects', () {
      final game = GameController();
      play(game, ['e2']);
      expect(targetsOf(game), {'e3', 'e4'});
      play(game, ['g1']);
      expect(game.selectedSquare, 'g1');
      expect(targetsOf(game), {'f3', 'h3'});
      play(game, ['g1']);
      expect(game.selectedSquare, isNull);
      expect(targetsOf(game), isEmpty);
    });

    test('ignores empty squares and the other side', () {
      final game = GameController();
      expect(game.tapSquare('e4'), isFalse);
      expect(game.tapSquare('e7'), isFalse);
    });

    test('an illegal target deselects without moving', () {
      final game = GameController();
      play(game, ['e2', 'e5']);
      expect(game.selectedSquare, isNull);
      expect(game.pieceAt('e2')?.type, PieceType.pawn);
      expect(game.isWhiteTurn, isTrue);
    });
  });

  group('moves', () {
    test('alternate turns and mark captures', () {
      final game = GameController();
      play(game, ['e2', 'e4']);
      expect(game.isWhiteTurn, isFalse);
      play(game, ['d7', 'd5', 'e4']);
      expect(game.isCaptureTarget('d5'), isTrue);
      expect(game.isCaptureTarget('e5'), isFalse);
      play(game, ['d5']);
      expect(game.pieceAt('d5')?.isWhite, isTrue);
      expect(game.pieceAt('e4'), isNull);
    });

    test('a pinned piece cannot expose its king', () {
      final game = GameController(fen: '4r1k1/8/8/8/8/8/4N3/4K3 w - - 0 1');
      play(game, ['e2']);
      expect(targetsOf(game), isEmpty);
    });

    test('castling on either side also moves the rook', () {
      const fen = 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1';
      final kingside = GameController(fen: fen);
      play(kingside, ['e1', 'g1']);
      expect(kingside.pieceAt('g1')?.type, PieceType.king);
      expect(kingside.pieceAt('f1')?.type, PieceType.rook);
      expect(kingside.pieceAt('h1'), isNull);

      final queenside = GameController(fen: fen);
      play(queenside, ['e1', 'c1']);
      expect(queenside.pieceAt('d1')?.type, PieceType.rook);
      expect(queenside.pieceAt('a1'), isNull);
    });

    test('castling through an attacked square is not offered', () {
      final game = GameController(fen: '4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1');
      play(game, ['e1']);
      expect(game.isLegalTarget('g1'), isFalse);
      expect(game.isLegalTarget('c1'), isTrue);
    });

    test('en passant is marked as a capture and removes the pawn', () {
      final game = GameController();
      play(game, ['e2', 'e4', 'a7', 'a6', 'e4', 'e5', 'd7', 'd5', 'e5']);
      expect(game.isCaptureTarget('d6'), isTrue);
      play(game, ['d6']);
      expect(game.pieceAt('d5'), isNull);
      expect(game.pieceAt('d6')?.isWhite, isTrue);
    });
  });

  group('promotion', () {
    const fen = '7k/P7/8/8/8/8/8/K7 w - - 0 1';

    for (final type in GameController.promotionChoices) {
      test('can become a ${type.name}', () {
        final game = GameController(fen: fen);
        play(game, ['a7', 'a8']);
        expect(game.promotionSquare, 'a8');
        expect(game.tapSquare('a1'), isFalse);
        game.promote(type);
        expect(game.pieceAt('a8')?.type, type);
        expect(game.promotionSquare, isNull);
        expect(game.isWhiteTurn, isFalse);
      });
    }

    test('cancelling keeps the pawn selected and the turn unchanged', () {
      final game = GameController(fen: fen);
      play(game, ['a7', 'a8']);
      game.cancelPromotion();
      expect(game.selectedSquare, 'a7');
      expect(game.pieceAt('a7')?.type, PieceType.pawn);
      expect(game.isWhiteTurn, isTrue);
    });
  });
}
