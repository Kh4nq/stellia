import 'dart:async';
import 'dart:js_interop';

@JS('isSecureContext')
external bool get _secure;
@JS('DeviceOrientationEvent')
external _OrientationConstructor? get _constructor;
@JS('screen.orientation.angle')
external double? get _screenAngle;
@JS('window.orientation')
external double? get _legacyAngle;
@JS('window.addEventListener')
external void _listen(JSString name, JSFunction callback);
@JS('window.removeEventListener')
external void _unlisten(JSString name, JSFunction callback);

extension type _OrientationConstructor(JSObject _) implements JSObject {
  external JSFunction? get requestPermission;
  @JS('requestPermission')
  external JSPromise<JSString> askPermission();
}

extension type _OrientationEvent(JSObject _) implements JSObject {
  external double? get beta;
  external double? get gamma;
}

@JS('screen.orientation')
external JSObject? get _screenOrientation;

bool get ticketMotionAvailable => _secure && _constructor != null;

Future<bool> requestTicketMotion() async {
  if (!ticketMotionAvailable) return false;
  final capability = _constructor!;
  try {
    return capability.requestPermission == null ||
        (await capability.askPermission().toDart).toDart == 'granted';
  } catch (_) {
    return false;
  }
}

final ticketMotionSamples = Stream<(double, double, int)>.multi((stream) {
  final callback = ((_OrientationEvent event) {
    if (event.gamma case final x?) {
      if (event.beta case final y?) {
        final angle =
            (_screenOrientation == null ? null : _screenAngle) ??
            _legacyAngle ??
            0;
        stream.add((x, y, angle.toInt()));
      }
    }
  }).toJS;
  _listen('deviceorientation'.toJS, callback);
  stream.onCancel = () => _unlisten('deviceorientation'.toJS, callback);
}, isBroadcast: true);
