import 'dart:async';
import 'dart:math' as math;
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

/// Counts down for one side at a time and notifies once per displayed second.
///
/// Time is measured from timestamps. The timer only refreshes the display, so
/// late ticks or a paused app cannot give a player extra time.
class ChessClock extends ChangeNotifier {
  ChessClock({required this.initialTime, required this.onTimeout})
    : _white = initialTime,
      _black = initialTime;

  final Duration initialTime;

  /// Called with whether it was White who ran out of time.
  final ValueChanged<bool> onTimeout;

  Duration _white;
  Duration _black;
  bool? _runningSide;
  DateTime? _measuredAt;
  Timer? _timer;

  bool get isRunning => _runningSide != null;

  bool isRunningFor({required bool isWhite}) => _runningSide == isWhite;

  /// Rounded up, so 0 only appears once the time has really run out.
  int secondsLeft({required bool isWhite}) =>
      ((isWhite ? _white : _black).inMicroseconds /
              Duration.microsecondsPerSecond)
          .ceil();

  /// Runs the clock for one side and pauses the other.
  void start({required bool isWhite}) {
    _measure();
    _runningSide = isWhite;
    _measuredAt = clock.now();
    _scheduleTick();
    notifyListeners();
  }

  void stop() {
    if (!isRunning) return;
    _measure();
    _halt();
    notifyListeners();
  }

  /// Stops and gives both sides their full time back.
  void reset() {
    _halt();
    _white = initialTime;
    _black = initialTime;
    notifyListeners();
  }

  /// Brings the running side up to date, and reports a timeout if its time
  /// ran out before the timer had a chance to fire.
  void sync() {
    final side = _runningSide;
    if (side == null) return;
    _measure();
    if ((side ? _white : _black) > Duration.zero) {
      _scheduleTick();
      notifyListeners();
    } else {
      _halt();
      notifyListeners();
      onTimeout(side);
    }
  }

  void _measure() {
    final side = _runningSide;
    final measuredAt = _measuredAt;
    if (side == null || measuredAt == null) return;

    final now = clock.now();
    _measuredAt = now;
    // Never negative, even if the device's clock is set back.
    final elapsed = math.max(0, now.difference(measuredAt).inMicroseconds);
    final left = (side ? _white : _black).inMicroseconds - elapsed;
    final remaining = Duration(microseconds: math.max(0, left));
    if (side) {
      _white = remaining;
    } else {
      _black = remaining;
    }
  }

  /// Wakes up when the displayed second is due to change.
  void _scheduleTick() {
    _timer?.cancel();
    final remaining = _runningSide! ? _white : _black;
    final partial = remaining.inMicroseconds % Duration.microsecondsPerSecond;
    final wait = partial == 0 ? Duration.microsecondsPerSecond : partial;
    // Timers drop fractions of a millisecond, so round up to avoid waking
    // just before the second changes.
    _timer = Timer(Duration(milliseconds: (wait / 1000).ceil()), sync);
  }

  void _halt() {
    _timer?.cancel();
    _timer = null;
    _runningSide = null;
    _measuredAt = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
