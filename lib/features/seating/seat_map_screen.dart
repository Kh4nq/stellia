import 'package:material_ui/material_ui.dart';

import 'data/mock_venue.dart';
import 'data/venue.dart';
import 'map/seat_map_painter.dart';

class SeatMapScreen extends StatelessWidget {
  const SeatMapScreen({super.key});

  static const _previewSelection = {'VIP-A-B02', 'VIP-A-B03'};
  static final _painter = SeatMapPainter(mockVenue, _previewSelection);

  @override
  Widget build(BuildContext context) {
    final subtitleStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: SeatMapColors.secondaryText);
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Chọn vị trí',
                          style: TextStyle(fontFamily: 'serif', fontSize: 34),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Stellia Arena', style: subtitleStyle),
                            Text(
                              '${mockVenue.positions.length} vị trí',
                              style: subtitleStyle,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          spacing: 8,
                          children: [
                            const Expanded(
                              child: _ZoneLabel('Tất cả', active: true),
                            ),
                            for (final zone in SeatZone.values)
                              Expanded(child: _ZoneLabel(zone.label)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AspectRatio(
                          aspectRatio: mockVenue.size.aspectRatio,
                          child: Semantics(
                            label: 'Sơ đồ Stellia Arena, 200 vị trí',
                            image: true,
                            child: RepaintBoundary(
                              child: CustomPaint(painter: _painter),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Row(
                          spacing: 8,
                          children: [
                            _ViewControl(Icons.remove, 'Thu nhỏ'),
                            _ViewControl(Icons.add, 'Phóng to'),
                            Spacer(),
                            _ViewControl(Icons.refresh, 'Đặt lại góc nhìn'),
                          ],
                        ),
                        const SizedBox(height: 9),
                        const Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            _LegendItem('Còn trống', SeatMapColors.lavender),
                            _LegendItem('Đang chọn', SeatMapColors.pink),
                            _LegendItem('Đã đặt', SeatMapColors.booked),
                            _LegendItem('Bị khóa', SeatMapColors.locked),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const _TicketPreview(selection: _previewSelection),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoneLabel extends StatelessWidget {
  const _ZoneLabel(this.label, {this.active = false});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? SeatMapColors.lavender : SeatMapColors.panel,
        border: Border.all(
          color: active ? SeatMapColors.lavender : SeatMapColors.border,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: active ? const Color(0xFF16182B) : null,
          ),
        ),
      ),
    );
  }
}

class _ViewControl extends StatelessWidget {
  const _ViewControl(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      onPressed: null,
      tooltip: label,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        disabledBackgroundColor: SeatMapColors.panel,
        disabledForegroundColor: SeatMapColors.secondaryText,
        side: const BorderSide(color: SeatMapColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: SeatMapColors.secondaryText,
          ),
        ),
      ],
    );
  }
}

class _TicketPreview extends StatelessWidget {
  const _TicketPreview({required this.selection});

  final Set<String> selection;

  @override
  Widget build(BuildContext context) {
    final total = mockVenue.positions
        .where((seat) => selection.contains(seat.id))
        .fold(0, (sum, seat) => sum + seat.zone.price);
    final price = total.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]}.',
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SeatMapColors.panel,
        border: Border.all(color: SeatMapColors.border),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'VỊ TRÍ CỦA BẠN',
              style: TextStyle(fontSize: 11, color: SeatMapColors.lavender),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${selection.length.toString().padLeft(2, '0')} vé đã chọn',
                ),
                Text(
                  '$price ₫',
                  style: const TextStyle(color: SeatMapColors.pink),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                disabledBackgroundColor: const Color(0xFF817AA7),
                disabledForegroundColor: const Color(0xFF16182B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Xem vé đã chọn'),
            ),
          ],
        ),
      ),
    );
  }
}
