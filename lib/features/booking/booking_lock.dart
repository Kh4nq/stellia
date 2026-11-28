import 'dart:async';
import 'dart:collection';

final _waiters = Queue<Completer<void>>();
bool _busy = false;

Future<T> runBookingTransaction<T>(Future<T> Function() action) async {
  if (_busy) {
    final pending = Completer<void>();
    _waiters.addLast(pending);
    await pending.future;
  } else {
    _busy = true;
  }
  try {
    return await action();
  } finally {
    if (_waiters.isEmpty) {
      _busy = false;
    } else {
      _waiters.removeFirst().complete();
    }
  }
}
