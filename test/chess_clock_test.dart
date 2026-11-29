import 'package:chess_concept/controllers/chess_clock.dart';
import 'package:chess_concept/controllers/game_controller.dart';
import 'package:chess_concept/model/game_result.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('only the running side counts down, once per second', (
    tester,
  ) async {
    var updates = 0;
    final chessClock = ChessClock(
      initialTime: const Duration(seconds: 60),
      onTimeout: (_) {},
    );
    addTearDown(chessClock.dispose);
    chessClock.start(isWhite: true);
    chessClock.addListener(() => updates++);

    await tester.pump(const Duration(milliseconds: 999));
    expect(chessClock.secondsLeft(isWhite: true), 60);
    await tester.pump(const Duration(milliseconds: 1));
    expect(chessClock.secondsLeft(isWhite: true), 59);
    await tester.pump(const Duration(seconds: 4));
    expect(chessClock.secondsLeft(isWhite: true), 55);
    expect(chessClock.secondsLeft(isWhite: false), 60);
    expect(updates, 5);
    chessClock.stop();
  });

  testWidgets('keeps part seconds when switching sides', (tester) async {
    final chessClock = ChessClock(
      initialTime: const Duration(seconds: 60),
      onTimeout: (_) {},
    );
    addTearDown(chessClock.dispose);
    for (var i = 0; i < 4; i++) {
      chessClock.start(isWhite: true);
      await tester.pump(const Duration(milliseconds: 500));
      chessClock.start(isWhite: false);
      await tester.pump(const Duration(milliseconds: 250));
    }
    chessClock.stop();
    expect(chessClock.secondsLeft(isWhite: true), 58);
    expect(chessClock.secondsLeft(isWhite: false), 59);

    await tester.pump(const Duration(seconds: 10));
    expect(chessClock.secondsLeft(isWhite: true), 58);
  });

  testWidgets('times out exactly once and then stops', (tester) async {
    final timeouts = <bool>[];
    final chessClock = ChessClock(
      initialTime: const Duration(seconds: 3),
      onTimeout: timeouts.add,
    );
    addTearDown(chessClock.dispose);
    chessClock.start(isWhite: false);
    await tester.pump(const Duration(milliseconds: 2999));
    expect(timeouts, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    expect(timeouts, [false]);
    expect(chessClock.isRunning, isFalse);
    expect(chessClock.secondsLeft(isWhite: false), 0);
  });

  test('a late tap cannot move after time ran out in the background', () {
    var now = DateTime(2026);
    withClock(Clock(() => now), () {
      final game = GameController()..start();
      addTearDown(game.dispose);
      game.tapSquare('e2');
      now = now.add(const Duration(minutes: 6));
      expect(game.tapSquare('e4'), isFalse);
      expect(game.lastMove, isNull);
      expect(game.result?.reason, GameEndReason.timeout);
      expect(game.result?.whiteWon, isFalse);
    });
  });

  test('setting the device clock back does not add time', () {
    var now = DateTime(2026);
    withClock(Clock(() => now), () {
      final chessClock = ChessClock(
        initialTime: const Duration(seconds: 60),
        onTimeout: (_) {},
      );
      addTearDown(chessClock.dispose);
      chessClock.start(isWhite: true);
      now = now.subtract(const Duration(hours: 1));
      chessClock.stop();
      expect(chessClock.secondsLeft(isWhite: true), 60);
    });
  });

  testWidgets('moves switch the clock, and restart refills it', (tester) async {
    final game = GameController()..start();
    addTearDown(game.dispose);
    await tester.pump(const Duration(seconds: 5));
    game
      ..tapSquare('e2')
      ..tapSquare('e4');
    expect(game.clock.isRunningFor(isWhite: false), isTrue);
    await tester.pump(const Duration(seconds: 3));
    expect(game.clock.secondsLeft(isWhite: true), 295);
    expect(game.clock.secondsLeft(isWhite: false), 297);

    game.restart();
    expect(game.clock.isRunningFor(isWhite: true), isTrue);
    expect(game.clock.secondsLeft(isWhite: true), 300);
    expect(game.clock.secondsLeft(isWhite: false), 300);
    expect(game.pieceAt('e2'), isNotNull);
    expect(game.lastMove, isNull);
    game.clock.stop();
  });

  group('when White runs out of time', () {
    // Black's material, and any white pieces, decide between loss and draw.
    const cases = {
      'a full set wins': (
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        true,
      ),
      'a pawn wins': ('4k3/4p3/8/8/8/8/8/Q3K3 w - - 0 1', true),
      'a bare king draws': ('4k3/8/8/8/8/8/8/R3K3 w - - 0 1', false),
      'a knight against a queen draws': (
        '4k1n1/8/8/8/8/8/8/Q3K3 w - - 0 1',
        false,
      ),
      'a knight against a rook wins': (
        '4k1n1/8/8/8/8/8/8/R3K3 w - - 0 1',
        true,
      ),
      'two knights against a queen win': (
        '4k1nn/8/8/8/8/8/8/Q3K3 w - - 0 1',
        true,
      ),
      'a bishop against a rook draws': (
        '4kb2/8/8/8/8/8/8/R3K3 w - - 0 1',
        false,
      ),
      'a bishop against a pawn wins': ('4kb2/8/8/8/8/8/P7/4K3 w - - 0 1', true),
      'bishops on opposite colours win': (
        '4kb2/8/8/8/8/8/8/4KB2 w - - 0 1',
        true,
      ),
    };
    cases.forEach((name, testCase) {
      final (fen, blackWins) = testCase;
      testWidgets(name, (tester) async {
        final game = GameController(
          fen: fen,
          timePerSide: const Duration(seconds: 2),
        )..start();
        addTearDown(game.dispose);
        await tester.pump(const Duration(seconds: 2));
        expect(game.result?.whiteWon, blackWins ? isFalse : isNull);
        expect(
          game.result?.reason,
          blackWins
              ? GameEndReason.timeout
              : GameEndReason.timeoutWithoutMatingMaterial,
        );
      });
    });
  });
}
