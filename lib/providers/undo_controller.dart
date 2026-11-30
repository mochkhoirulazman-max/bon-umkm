import 'dart:async';

import 'package:flutter/foundation.dart';

class UndoState {
  const UndoState({
    required this.transactionId,
    required this.message,
    required this.remainingSeconds,
  });

  final String transactionId;
  final String message;
  final int remainingSeconds;

  UndoState copyWith({int? remainingSeconds}) {
    return UndoState(
      transactionId: transactionId,
      message: message,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
    );
  }
}

/// Isolated Undo timer controller using ValueNotifier so 1-second ticks
/// never trigger CashbookProvider.notifyListeners() or HomeScreen rebuilds.
class UndoController {
  final ValueNotifier<UndoState?> state = ValueNotifier<UndoState?>(null);

  Timer? _timer;
  Future<void> Function(String txId)? _onUndo;
  bool _disposed = false;

  void show({
    required String transactionId,
    required String message,
    required Future<void> Function(String txId) onUndo,
    int seconds = 5,
  }) {
    if (_disposed) return;
    _timer?.cancel();
    _onUndo = onUndo;
    state.value = UndoState(
      transactionId: transactionId,
      message: message,
      remainingSeconds: seconds,
    );

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      final current = state.value;
      if (current == null) {
        timer.cancel();
        return;
      }
      final next = current.remainingSeconds - 1;
      if (next <= 0) {
        timer.cancel();
        _onUndo = null;
        state.value = null;
      } else {
        state.value = current.copyWith(remainingSeconds: next);
      }
    });
  }

  Future<void> triggerUndo() async {
    final current = state.value;
    final callback = _onUndo;
    _timer?.cancel();
    _onUndo = null;
    if (!_disposed) {
      state.value = null;
    }
    if (current != null && callback != null) {
      await callback(current.transactionId);
    }
  }

  void dismiss() {
    _timer?.cancel();
    _onUndo = null;
    if (!_disposed) {
      state.value = null;
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _onUndo = null;
    state.dispose();
  }
}
