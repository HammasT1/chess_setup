import 'package:chess/chess.dart' as chess;
import 'package:flutter/foundation.dart';
import '../model/board_move.dart';
import '../model/chess_piece.dart';
import '../model/game_result.dart';
import 'chess_clock.dart';

/// Holds the state of one chess game, including its clock and result, and
/// turns square taps into legal moves.
///
/// Squares use algebraic names such as `e4`. The rules come from the `chess`
/// package, which stays private to this class.
class GameController extends ChangeNotifier {
  /// Starts from [fen], or from the standard position when it is omitted.
  ///
  /// The clock stays stopped until [start] is called.
  GameController({
    String? fen,
    Duration timePerSide = const Duration(minutes: 5),
  }) : _initialFen = fen ?? chess.Chess.DEFAULT_POSITION {
    clock = ChessClock(initialTime: timePerSide, onTimeout: _onTimeout);
    _setUp();
  }

  /// Every square from a8 to h1, in the order the board is drawn.
  static final List<String> squares = List.unmodifiable([
    for (var rank = 8; rank >= 1; rank--)
      for (final file in 'abcdefgh'.split('')) '$file$rank',
  ]);

  static const List<PieceType> promotionChoices = [
    PieceType.queen,
    PieceType.rook,
    PieceType.bishop,
    PieceType.knight,
  ];

  final String _initialFen;
  late final ChessClock clock;
  late chess.Chess _game;
  String? _selectedSquare;
  List<chess.Move> _selectedMoves = const [];
  String? _promotionSquare;
  BoardMove? _lastMove;
  GameResult? _result;

  // One entry per position reached, for spotting threefold repetition.
  final List<String> _positionKeys = [];

  bool get isWhiteTurn => _game.turn == chess.Color.WHITE;

  String? get selectedSquare => _selectedSquare;

  /// The square a pawn is about to promote on, while a piece is being chosen.
  String? get promotionSquare => _promotionSquare;

  /// The most recent move. Each move is a new object, even if it repeats an
  /// earlier one, so the board can tell when to animate.
  BoardMove? get lastMove => _lastMove;

  /// How the game ended, or null while it is still being played.
  GameResult? get result => _result;

  /// The square of the king in check, or null if there is no check.
  String? get checkedKingSquare =>
      _game.in_check ? chess.Chess.algebraic(_game.kings[_game.turn]) : null;

  ChessPiece? pieceAt(String square) {
    final piece = _game.get(square);
    if (piece == null) return null;
    return ChessPiece(
      PieceType.fromCode(piece.type.name),
      isWhite: piece.color == chess.Color.WHITE,
    );
  }

  /// Whether the selected piece can legally move to [square].
  bool isLegalTarget(String square) =>
      _selectedMoves.any((move) => move.toAlgebraic == square);

  /// Whether moving the selected piece to [square] captures something,
  /// including en passant, where the target square itself is empty.
  bool isCaptureTarget(String square) => _selectedMoves.any(
    (move) => move.toAlgebraic == square && move.captured != null,
  );

  /// Starts the clock for the side to move.
  void start() {
    if (_result == null) clock.start(isWhite: isWhiteTurn);
  }

  /// Sets up the starting position again with full clocks, and starts.
  void restart() {
    _setUp();
    clock.reset();
    start();
    notifyListeners();
  }

  /// Selects, deselects or moves depending on what is on [square].
  ///
  /// Promotions wait for [promote] or [cancelPromotion]. Returns whether the
  /// tap changed anything.
  bool tapSquare(String square) {
    clock.sync();
    if (_result != null || _promotionSquare != null) return false;

    if (isLegalTarget(square)) {
      final move = _selectedMoves.firstWhere((m) => m.toAlgebraic == square);
      if (move.promotion != null) {
        _promotionSquare = square;
        notifyListeners();
      } else {
        _play(move);
      }
      return true;
    }

    final piece = pieceAt(square);
    final canSelect =
        piece != null &&
        piece.isWhite == isWhiteTurn &&
        square != _selectedSquare;
    if (!canSelect && _selectedSquare == null) return false;

    if (canSelect) {
      _selectedSquare = square;
      _selectedMoves = _game.generate_moves({'square': square});
    } else {
      _clearSelection();
    }
    notifyListeners();
    return true;
  }

  /// Finishes the pending promotion with [type], one of [promotionChoices].
  void promote(PieceType type) {
    // A timeout found here clears the pending promotion.
    clock.sync();
    final square = _promotionSquare;
    if (square == null) return;
    _play(
      _selectedMoves.firstWhere(
        (m) => m.toAlgebraic == square && m.promotion?.name == type.code,
      ),
    );
  }

  /// Drops the pending promotion and leaves the pawn selected.
  void cancelPromotion() {
    if (_promotionSquare == null) return;
    _promotionSquare = null;
    notifyListeners();
  }

  void _play(chess.Move move) {
    _lastMove = _describe(move);
    _game.make_move(move);
    _clearSelection();
    _positionKeys.add(_positionKey());
    _result = _findResult();
    if (_result != null) {
      clock.stop();
    } else if (clock.isRunning) {
      clock.start(isWhite: isWhiteTurn);
    }
    notifyListeners();
  }

  void _setUp() {
    _game = chess.Chess.fromFEN(_initialFen);
    _clearSelection();
    _lastMove = null;
    _positionKeys
      ..clear()
      ..add(_positionKey());
    _result = _findResult();
  }

  /// Checks for an ending on the board. Checkmate comes first because it
  /// still counts when the same move would also complete a draw.
  GameResult? _findResult() {
    if (_game.generate_moves().isEmpty) {
      return _game.in_check
          ? GameResult.win(
              byWhite: !isWhiteTurn,
              reason: GameEndReason.checkmate,
            )
          : const GameResult.draw(GameEndReason.stalemate);
    }
    if (_game.insufficient_material) {
      return const GameResult.draw(GameEndReason.insufficientMaterial);
    }
    final current = _positionKeys.last;
    if (_positionKeys.where((key) => key == current).length >= 3) {
      return const GameResult.draw(GameEndReason.threefoldRepetition);
    }
    // Counted in single moves, so 100 is fifty by each side.
    if (_game.half_moves >= 100) {
      return const GameResult.draw(GameEndReason.fiftyMoveRule);
    }
    return null;
  }

  /// Identifies a position by its pieces, side to move, castling rights and
  /// any en passant capture.
  ///
  /// FEN, and so the package's own repetition check, names the en passant
  /// square after every double pawn move. The rules only count it when the
  /// capture is legal, so it is dropped here otherwise.
  String _positionKey() {
    final fields = _game.fen.split(' ').sublist(0, 4);
    final canCaptureEnPassant =
        fields[3] != '-' &&
        _game.generate_moves().any(
          (move) => move.flags & chess.Chess.BITS_EP_CAPTURE != 0,
        );
    if (!canCaptureEnPassant) fields[3] = '-';
    return fields.join(' ');
  }

  void _onTimeout(bool whiteRanOut) {
    _clearSelection();
    _result = _canCheckmate(isWhite: !whiteRanOut)
        ? GameResult.win(byWhite: !whiteRanOut, reason: GameEndReason.timeout)
        : const GameResult.draw(GameEndReason.timeoutWithoutMatingMaterial);
    notifyListeners();
  }

  /// Whether a side's pieces could give checkmate, even if only with the
  /// opponent's help. Without that, running out of time is a draw.
  bool _canCheckmate({required bool isWhite}) {
    final own = <PieceType>[];
    final opposing = <PieceType>[];
    final bishopSquareColors = <int>{};
    for (final (index, square) in squares.indexed) {
      final piece = pieceAt(square);
      if (piece == null || piece.type == PieceType.king) continue;
      (piece.isWhite == isWhite ? own : opposing).add(piece.type);
      if (piece.type == PieceType.bishop) {
        bishopSquareColors.add((index ~/ 8 + index % 8) % 2);
      }
    }

    if (own.isEmpty) return false;
    if (own.any(
      (type) =>
          type == PieceType.pawn ||
          type == PieceType.rook ||
          type == PieceType.queen,
    )) {
      return true;
    }
    if (own.contains(PieceType.knight)) {
      // A lone knight can only mate if an opposing piece other than a queen
      // blocks the king's escape.
      return own.length > 1 || opposing.any((type) => type != PieceType.queen);
    }
    // Only bishops. If every bishop is on one square colour, mate needs an
    // opposing pawn or knight to block the squares of the other colour.
    return bishopSquareColors.length > 1 ||
        opposing.contains(PieceType.pawn) ||
        opposing.contains(PieceType.knight);
  }

  /// Must run before [move] is made, while its pieces are still in place.
  BoardMove _describe(chess.Move move) {
    final from = move.fromAlgebraic;
    final to = move.toAlgebraic;
    final rank = from[1];
    final isEnPassant = move.flags & chess.Chess.BITS_EP_CAPTURE != 0;
    final isKingside = move.flags & chess.Chess.BITS_KSIDE_CASTLE != 0;
    final isQueenside = move.flags & chess.Chess.BITS_QSIDE_CASTLE != 0;

    String? capturedSquare;
    if (move.captured != null) {
      // An en passant pawn is beside the capturing pawn, not on its target.
      capturedSquare = isEnPassant ? '${to[0]}$rank' : to;
    }

    return BoardMove(
      from: from,
      to: to,
      piece: pieceAt(from)!,
      captured: capturedSquare == null ? null : pieceAt(capturedSquare),
      capturedSquare: capturedSquare,
      rookFrom: isKingside
          ? 'h$rank'
          : isQueenside
          ? 'a$rank'
          : null,
      rookTo: isKingside
          ? 'f$rank'
          : isQueenside
          ? 'd$rank'
          : null,
    );
  }

  void _clearSelection() {
    _selectedSquare = null;
    _selectedMoves = const [];
    _promotionSquare = null;
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }
}
