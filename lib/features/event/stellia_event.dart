import 'dart:math' as math;

import '../seating/data/mock_venue.dart';
import '../seating/data/venue.dart';

enum LineupArtist {
  quangHung(
    'Quang Hùng MasterD',
    'assets/event/quang.webp',
    portraitAsset: null,
  ),
  duongDomic('Dương Domic', 'assets/event/duong.webp'),
  congb('CONGB', 'assets/event/congb.webp'),
  captainBoy('Captain Boy', 'assets/event/captain.webp');

  const LineupArtist(this.displayName, this.artworkAsset, {this.portraitAsset});

  final String displayName;
  final String artworkAsset;
  final String? portraitAsset;
}

abstract final class StelliaEvent {
  static const brand = 'STELLIA';
  static const id = 'stellia-20261219';
  static const titleLead = 'Hẹn giữa những';
  static const titleEnd = 'vì sao';
  static const name = '$titleLead $titleEnd';
  static const tagline = 'A Night Among the Stars';
  static const venue = 'Stellia Arena';
  static const city = 'TP. Hồ Chí Minh';
  static const timeZone = 'Asia/Ho_Chi_Minh';
  static const utcOffset = Duration(hours: 7);
  static const lineup = LineupArtist.values;
  static const categories = SeatZone.values;
  static const disclosure =
      'Sự kiện giả lập cho đồ án sinh viên. Dàn nghệ sĩ là minh họa, không phải thông báo chính thức hay xác nhận tham gia.';

  static final startsAt = DateTime.utc(2026, 12, 19, 19).subtract(utcOffset);
  static final _eventClock = startsAt.add(utcOffset);
  static int get capacity => mockVenue.capacity;
  static int get startingPrice =>
      categories.map((zone) => zone.price).reduce(math.min);
  static String get dateLabel =>
      '${_two(_eventClock.day)}.${_two(_eventClock.month)}.${_eventClock.year}';
  static String get timeLabel =>
      '${_two(_eventClock.hour)}:${_two(_eventClock.minute)}';
  static String get weekdayLabel => const [
    'Thứ Hai',
    'Thứ Ba',
    'Thứ Tư',
    'Thứ Năm',
    'Thứ Sáu',
    'Thứ Bảy',
    'Chủ nhật',
  ][_eventClock.weekday - 1];
  static String get offsetLabel =>
      'UTC+${_two(utcOffset.inHours)}:${_two(utcOffset.inMinutes % 60)}';

  static String _two(int number) => '$number'.padLeft(2, '0');
}
