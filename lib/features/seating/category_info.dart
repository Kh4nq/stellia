import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../booking/ticket_format.dart';
import 'arena_controls.dart';
import 'data/venue.dart';
import 'seat_selection_controller.dart';

class CategoryInfo extends StatelessWidget {
  const CategoryInfo({
    required this.selection,
    required this.category,
    this.expanded = false,
    super.key,
  });

  final SeatSelectionController selection;
  final SeatZone? category;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final zone = category;
    if (zone == null) {
      return expanded
          ? Text(
              '${selection.venue.capacity} khách · 3 hạng vé',
              style: const TextStyle(
                color: StelliaPalette.secondaryText,
                fontSize: 12,
              ),
            )
          : const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => StelliaSurface(
        radius: 13,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 3,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ZoneGlyph(zone),
                      const SizedBox(width: 6),
                      Text(
                        '${zone.nameOnMap} · ${zone.label}',
                        style: TextStyle(
                          color: zoneColor(zone),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${formatPrice(zone.price)} / vé',
                    style: const TextStyle(
                      color: StelliaPalette.pink,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (expanded)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    zone.description,
                    style: const TextStyle(
                      fontSize: 11,
                      color: StelliaPalette.secondaryText,
                    ),
                  ),
                ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runAlignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    selection.ready
                        ? '${selection.availableFor(zone)} / ${selection.venue.capacityFor(zone)} vé còn'
                        : 'Chưa tải số vé',
                    style: const TextStyle(fontSize: 11),
                  ),
                  Text(
                    zone.entrance,
                    style: const TextStyle(
                      fontSize: 10,
                      color: StelliaPalette.secondaryText,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showBenefits(context, zone),
                    style: TextButton.styleFrom(
                      foregroundColor: StelliaPalette.lavender,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Quyền lợi'),
                  ),
                ],
              ),
              if (selection.venue.capacityFor(zone) == 0 ||
                  (selection.ready && selection.availableFor(zone) == 0))
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: Text(
                    selection.venue.capacityFor(zone) == 0
                        ? 'Không có vị trí phù hợp với bộ lọc.'
                        : 'Không còn vé khả dụng ở hạng này.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StelliaPalette.pink,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showBenefits(BuildContext context, SeatZone zone) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 465),
      backgroundColor: Colors.transparent,
      builder: (context) => StelliaSurface(
        radius: 24,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: StelliaGrip()),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Quyền lợi ${zone.nameOnMap}',
                        style: StelliaType.title(34),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng quyền lợi',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  zone.description,
                  style: const TextStyle(
                    color: StelliaPalette.secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                for (final perk in zone.benefits)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: zoneColor(zone),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            perk,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  '${zone.entrance} · ${formatPrice(zone.price)} / vé',
                  style: const TextStyle(
                    color: StelliaPalette.pink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
