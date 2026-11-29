import 'package:chess/chess.dart' as chess;
import 'package:chess_concept/controllers/game_controller.dart';
import 'package:chess_concept/model/chess_piece.dart';
import 'package:chess_concept/model/game_result.dart';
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

  group('last move', () {
    test('describes a normal move and a capture', () {
      final game = GameController();
      expect(game.lastMove, isNull);
      play(game, ['e2', 'e4']);
      expect((game.lastMove?.from, game.lastMove?.to), ('e2', 'e4'));
      expect(game.lastMove?.capturedSquare, isNull);
      play(game, ['d7', 'd5', 'e4', 'd5']);
      expect(game.lastMove?.capturedSquare, 'd5');
      expect(game.lastMove?.captured?.isWhite, isFalse);
    });

    test('places an en passant capture beside the pawn, for both sides', () {
      final white = GameController(fen: '7k/8/8/3pP3/8/8/8/K7 w - d6 0 1');
      play(white, ['e5', 'd6']);
      expect(white.lastMove?.capturedSquare, 'd5');
      expect(white.lastMove?.captured?.isWhite, isFalse);

      final black = GameController(fen: '7k/8/8/8/3pP3/8/8/K7 b - e3 0 1');
      play(black, ['d4', 'e3']);
      expect(black.lastMove?.capturedSquare, 'e4');
      expect(black.lastMove?.captured?.isWhite, isTrue);
    });

    test('includes the rook when castling', () {
      const position = 'r3k2r/8/8/8/8/8/8/R3K2R';
      final white = GameController(fen: '$position w KQkq - 0 1');
      play(white, ['e1', 'g1']);
      expect((white.lastMove?.rookFrom, white.lastMove?.rookTo), ('h1', 'f1'));

      final black = GameController(fen: '$position b KQkq - 0 1');
      play(black, ['e8', 'c8']);
      expect((black.lastMove?.rookFrom, black.lastMove?.rookTo), ('a8', 'd8'));
    });

    test('keeps the pawn as the moving piece when promoting', () {
      final game = GameController(fen: '1r5k/P7/8/8/8/8/8/K7 w - - 0 1');
      play(game, ['a7', 'b8']);
      game.promote(PieceType.queen);
      expect(game.lastMove?.piece.type, PieceType.pawn);
      expect(game.lastMove?.captured?.type, PieceType.rook);
    });
  });

  test('reports which king is in check', () {
    final game = GameController(fen: '4k3/8/8/8/8/8/8/K6R w - - 0 1');
    expect(game.checkedKingSquare, isNull);
    play(game, ['h1', 'h8']);
    expect(game.checkedKingSquare, 'e8');
    play(game, ['e8', 'e7']);
    expect(game.checkedKingSquare, isNull);
  });

  group('game endings', () {
    const knightShuffle = ['g8', 'f6', 'g1', 'f3', 'f6', 'g8', 'f3', 'g1'];

    test('checkmate ends the game for the side that gave it', () {
      final game = GameController();
      play(game, ['f2', 'f3', 'e7', 'e5', 'g2', 'g4', 'd8']);
      expect(game.result, isNull);
      play(game, ['h4']);
      expect(game.result?.reason, GameEndReason.checkmate);
      expect(game.result?.whiteWon, isFalse);
      expect(game.tapSquare('e2'), isFalse);
    });

    test('stalemate is a draw', () {
      final game = GameController(fen: '7k/5K2/8/6Q1/8/8/8/8 w - - 0 1');
      play(game, ['g5', 'g6']);
      expect(game.result?.reason, GameEndReason.stalemate);
      expect(game.result?.isDraw, isTrue);
    });

    test('too little material is a draw', () {
      final game = GameController(fen: 'k7/8/8/8/8/8/1p6/K7 w - - 0 1');
      play(game, ['a1', 'b2']);
      expect(game.result?.reason, GameEndReason.insufficientMaterial);

      GameEndReason? reasonFor(String fen) =>
          GameController(fen: fen).result?.reason;
      expect(
        reasonFor('k1b5/8/8/8/8/8/8/KB6 w - - 0 1'),
        GameEndReason.insufficientMaterial,
      );
      expect(reasonFor('kb6/8/8/8/8/8/8/KB6 w - - 0 1'), isNull);
    });

    test('the third repetition is a draw, but the second is not', () {
      final game = GameController();
      const shuffle = ['g1', 'f3', 'g8', 'f6', 'f3', 'g1', 'f6', 'g8'];
      play(game, shuffle);
      expect(game.result, isNull);
      play(game, shuffle);
      expect(game.result?.reason, GameEndReason.threefoldRepetition);
    });

    test('repetition ignores an en passant square nobody can use', () {
      final game = GameController();
      play(game, ['e2', 'e4', ...knightShuffle]);
      expect(game.result, isNull);
      play(game, knightShuffle);
      expect(game.result?.reason, GameEndReason.threefoldRepetition);
    });

    test('repetition counts a lost en passant capture as a change', () {
      final game = GameController(fen: '4k1n1/8/8/8/3p4/8/4P3/4K1N1 w - - 0 1');
      play(game, ['e2', 'e4', ...knightShuffle, ...knightShuffle]);
      expect(game.result, isNull);
    });

    test('fifty moves without a capture or pawn move is a draw', () {
      final game = GameController(fen: '4k3/8/8/8/8/8/8/R3K3 w - - 99 80');
      play(game, ['a1', 'a2']);
      expect(game.result?.reason, GameEndReason.fiftyMoveRule);

      final pawn = GameController(fen: '4k3/8/8/8/8/8/P7/R3K3 w - - 99 80');
      play(pawn, ['a2', 'a3']);
      expect(pawn.result, isNull);
    });

    test('checkmate beats the fifty-move rule', () {
      final game = GameController(fen: '6k1/5ppp/8/8/8/8/8/R3K3 w - - 99 80');
      play(game, ['a1', 'a8']);
      expect(game.result?.reason, GameEndReason.checkmate);
      expect(game.result?.whiteWon, isTrue);
    });

    test('restarting clears the result and repetition history', () {
      final game = GameController();
      addTearDown(game.dispose);
      play(game, ['e2', 'e4', ...knightShuffle, ...knightShuffle]);
      expect(game.result, isNotNull);
      game.restart();
      expect(game.result, isNull);
      expect(game.isWhiteTurn, isTrue);
      play(game, ['e2', 'e4', ...knightShuffle]);
      expect(game.result, isNull);
    });
  });
}
