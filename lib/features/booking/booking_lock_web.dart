import 'dart:js_interop';

import 'booking_lock.dart' as fallback;

@JS('navigator.locks')
external _LockManager? get _locks;

extension type _LockManager(JSObject _) implements JSObject {
  external JSPromise<JSAny?> request(JSString name, JSFunction callback);
}

Future<T> runBookingTransaction<T>(Future<T> Function() action) async {
  final locks = _locks;
  if (locks == null) {
    return fallback.runBookingTransaction(action);
  }
  late T value;
  (Object, StackTrace)? failure;
  Future<JSAny?> apply() async {
    try {
      value = await action();
    } catch (error, trace) {
      failure = (error, trace);
    }
    return null;
  }

  await locks
      .request('stellia.booking-write'.toJS, (() => apply().toJS).toJS)
      .toDart;
  if (failure case (final error, final trace)) {
    Error.throwWithStackTrace(error, trace);
  }
  return value;
}
