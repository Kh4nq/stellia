String formatPrice(int price) =>
    '${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (match) => '${match[1]}.')} ₫';

String formatBookingTime(DateTime timestamp) {
  final local = timestamp.toLocal();
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${twoDigits(local.hour)}:${twoDigits(local.minute)} · ${twoDigits(local.day)}/${twoDigits(local.month)}/${local.year}';
}
