final _priceThousands = RegExp(r'(\d)(?=(\d{3})+$)');

String formatPrice(int price) =>
    '${price.toString().replaceAllMapped(_priceThousands, (match) => '${match[1]}.')}\u00a0₫';

String formatBookingTime(DateTime timestamp) {
  final local = timestamp.toLocal();
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${twoDigits(local.hour)}:${twoDigits(local.minute)} · ${twoDigits(local.day)}/${twoDigits(local.month)}/${local.year}';
}
