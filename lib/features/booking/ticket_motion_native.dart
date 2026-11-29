import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

bool get ticketMotionAvailable =>
    defaultTargetPlatform == TargetPlatform.android;

Future<bool> requestTicketMotion() async => ticketMotionAvailable;

final ticketMotionSamples = const EventChannel('stellia/ticket_motion')
    .receiveBroadcastStream()
    .map((value) {
      final sample = value as List<Object?>;
      return (
        (sample[0] as num).toDouble(),
        (sample[1] as num).toDouble(),
        (sample[2] as num).toInt(),
      );
    });
