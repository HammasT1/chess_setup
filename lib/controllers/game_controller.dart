import 'package:chess/chess.dart' as chess;
import 'package:flutter/foundation.dart';
import '../model/chess_piece.dart';

/// Holds the state of one chess game and turns square taps into legal moves.
///
/// Squares use algebraic names such as `e4`. The rules come from the `chess`
/// package, which stays private to this class.
class GameController extends ChangeNotifier {
  /// Starts from [fen], or from the standard position when it is omitted.
  GameController({String? fen})
    : _game = fen == null ? chess.Chess() : chess.Chess.fromFEN(fen);

  static const List<PieceType> promotionChoices = [
    PieceType.queen,
    PieceType.rook,
    PieceType.bishop,
    PieceType.knight,
  ];

  final chess.Chess _game;
  String? _selectedSquare;
  List<chess.Move> _selectedMoves = const [];
  String? _promotionSquare;

  bool get isWhiteTurn => _game.turn == chess.Color.WHITE;

  String? get selectedSquare => _selectedSquare;

  /// The square a pawn is about to promote on, while a piece is being chosen.
  String? get promotionSquare => _promotionSquare;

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

  /// Selects, deselects or moves depending on what is on [square].
  ///
  /// Promotions wait for [promote] or [cancelPromotion]. Returns whether the
  /// tap changed anything.
  bool tapSquare(String square) {
    if (_promotionSquare != null) return false;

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
    _game.make_move(move);
    _clearSelection();
    notifyListeners();
  }

  void _clearSelection() {
    _selectedSquare = null;
    _selectedMoves = const [];
    _promotionSquare = null;
  }
}
