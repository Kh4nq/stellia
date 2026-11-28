import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../../design/celestial_action.dart';
import '../event/stellia_event.dart';
import '../booking/ticket_format.dart';
import 'admission_editor.dart';
import 'arena_controls.dart';
import 'data/venue.dart';
import 'seat_selection_controller.dart';

typedef TicketSheetResult = ({String? seatId, bool checkout});

Future<TicketSheetResult?> showTicketSheet(
  BuildContext context,
  SeatSelectionController selection,
) async {
  ModalRoute<TicketSheetResult>? locateRoute;
  final result = await showModalBottomSheet<TicketSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 480),
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x87080A17),
    builder: (context) => LayoutBuilder(
      builder: (context, constraints) => ListenableBuilder(
        listenable: selection,
        builder: (context, _) {
          final textScale = MediaQuery.textScalerOf(context).scale(12) / 12;
          final desired = (157 + 78 * selection.lineCount) * textScale;
          final initial = (desired / constraints.maxHeight).clamp(.27, .66);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: initial,
            minChildSize: .26,
            maxChildSize: .68,
            snap: true,
            snapSizes: [initial],
            builder: (context, scroll) => StelliaSurface(
              radius: 23,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 5),
                      children: [
                        const Center(child: StelliaGrip()),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Vé đã chọn',
                                style: StelliaType.title(29),
                              ),
                            ),
                            if (selection.ticketCount > 0)
                              TextButton(
                                onPressed: selection.clear,
                                style: TextButton.styleFrom(
                                  foregroundColor: StelliaPalette.pink,
                                  textStyle: const TextStyle(fontSize: 11),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                  ),
                                ),
                                child: const Text('Bỏ chọn tất cả'),
                              ),
                            IconButton(
                              tooltip: 'Thu gọn vé',
                              onPressed: () => Navigator.pop(context),
                              color: StelliaPalette.lavender,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                              ),
                            ),
                          ],
                        ),
                        ..._lines(
                          context,
                          selection,
                          prefix: 'selected',
                          onLocate: (id) {
                            locateRoute = ModalRoute.of<TicketSheetResult>(
                              context,
                            );
                            Navigator.pop(context, (
                              seatId: id,
                              checkout: false,
                            ));
                          },
                        ),
                      ],
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 11),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TicketTotals(selection: selection),
                          const SizedBox(height: 6),
                          CelestialAction(
                            compact: true,
                            label: 'Tiếp tục đặt vé',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: selection.ticketCount == 0
                                ? null
                                : () => Navigator.pop<TicketSheetResult>(
                                    context,
                                    (seatId: null, checkout: true),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
  await locateRoute?.completed;
  return result;
}

class ArenaTicketPanel extends StatelessWidget {
  const ArenaTicketPanel({
    required this.selection,
    required this.onLocate,
    required this.compact,
    required this.category,
    super.key,
  });

  final SeatSelectionController selection;
  final ValueChanged<String> onLocate;
  final bool compact;
  final Widget category;

  @override
  Widget build(BuildContext context) => StelliaSurface(
    child: ListenableBuilder(
      listenable: selection,
      builder: (context, _) => ListView(
        key: const PageStorageKey('arena-ticket-panel'),
        padding: EdgeInsets.fromLTRB(13, compact ? 10 : 16, 13, 10),
        children: [
          Text(StelliaEvent.name, style: StelliaType.title(compact ? 24 : 38)),
          const SizedBox(height: 8),
          if (!compact || selection.ticketCount == 0) ...[
            category,
            const SizedBox(height: 12),
          ],
          if (selection.ticketCount > 0) ...[
            const Text('Vé đã chọn', style: StelliaType.caption),
            const SizedBox(height: 7),
            ..._lines(context, selection, prefix: 'panel', onLocate: onLocate),
            const SizedBox(height: 6),
            if (compact) ...[category, const SizedBox(height: 11)],
          ],
          const ArenaLegend(),
        ],
      ),
    ),
  );
}

List<Widget> _lines(
  BuildContext context,
  SeatSelectionController selection, {
  required String prefix,
  required ValueChanged<String> onLocate,
}) => [
  for (final floor in selection.selectedZones)
    _TicketTile(
      tileKey: ValueKey('$prefix-${floor.id}'),
      zone: floor.zone,
      title: floor.section,
      details:
          'Khu đứng tự do · ${selection.quantityFor(floor)} vé × ${formatPrice(floor.zone.price)}\n${formatPrice(selection.quantityFor(floor) * floor.zone.price)}',
      onRemove: () => selection.remove(floor.id),
      onLocate: () => onLocate(floor.id),
      onEdit: () => showAdmissionEditor(context, selection, floor),
    ),
  for (final seat in selection.selectedPositions)
    _TicketTile(
      tileKey: ValueKey('$prefix-${seat.id}'),
      zone: seat.zone,
      title: seat.id,
      details:
          '${seat.section} · ${seat.zone.label}\n${formatPrice(seat.zone.price)}',
      onRemove: () => selection.remove(seat.id),
      onLocate: () => onLocate(seat.id),
    ),
];

class TicketSummary extends StatefulWidget {
  const TicketSummary({
    required this.selection,
    required this.onExpand,
    super.key,
  });

  final SeatSelectionController selection;
  final VoidCallback onExpand;

  @override
  State<TicketSummary> createState() => _TicketSummaryState();
}

class _TicketSummaryState extends State<TicketSummary> {
  double _drag = 0;

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _drag = 0,
        onVerticalDragUpdate: (event) => _drag += event.primaryDelta ?? 0,
        onVerticalDragEnd: (event) {
          if (selection.ready &&
              (_drag < -24 || (event.primaryVelocity ?? 0) < -100)) {
            widget.onExpand();
          }
        },
        child: StelliaSurface(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF302640), Color(0xFF181A2E)],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 12, 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: StelliaGrip()),
                const SizedBox(height: 6),
                _TicketTotals(selection: selection),
                const SizedBox(height: 7),
                if (!selection.ready && !selection.loading) ...[
                  Text(
                    selection.storageError ?? 'Không thể tải vé đã lưu.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StelliaPalette.pink,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: selection.loadBookings,
                    child: const Text('Thử tải lại vé'),
                  ),
                ] else
                  CelestialAction(
                    compact: true,
                    onPressed: selection.ticketCount == 0
                        ? null
                        : widget.onExpand,
                    icon: Icons.keyboard_arrow_up_rounded,
                    label: selection.loading
                        ? 'Đang tải vé…'
                        : selection.ticketCount == 0
                        ? 'Chọn vị trí trên sơ đồ'
                        : 'Xem vé đã chọn',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({
    required this.tileKey,
    required this.zone,
    required this.title,
    required this.details,
    required this.onRemove,
    required this.onLocate,
    this.onEdit,
  });

  final Key tileKey;
  final SeatZone zone;
  final String title;
  final String details;
  final VoidCallback onRemove;
  final VoidCallback onLocate;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(
      color: const Color(0xFF22243C),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StelliaSurfaceTokens.controlRadius),
        side: const BorderSide(color: StelliaPalette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: tileKey,
        onTap: onLocate,
        dense: true,
        minLeadingWidth: 25,
        isThreeLine: true,
        contentPadding: const EdgeInsets.only(left: 10, right: 3),
        leading: DecoratedBox(
          decoration: BoxDecoration(
            color: zoneColor(zone).withAlpha(30),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SizedBox.square(
            dimension: 25,
            child: Center(child: ZoneGlyph(zone)),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: StelliaPalette.text,
          ),
        ),
        subtitle: Text(
          details,
          style: const TextStyle(
            fontSize: 10,
            color: StelliaPalette.secondaryText,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onEdit != null)
              IconButton(
                tooltip: 'Sửa số lượng $title',
                onPressed: onEdit,
                color: StelliaPalette.lavender,
                icon: const Icon(Icons.edit_outlined, size: 16),
              ),
            IconButton(
              tooltip: 'Bỏ $title',
              onPressed: onRemove,
              color: StelliaPalette.pink,
              icon: const Icon(Icons.close_rounded, size: 17),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TicketTotals extends StatelessWidget {
  const _TicketTotals({required this.selection});

  final SeatSelectionController selection;

  @override
  Widget build(BuildContext context) {
    final count = selection.ticketCount;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            count == 0
                ? 'Chưa chọn vé'
                : '${count.toString().padLeft(2, '0')} vé đã chọn',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StelliaPalette.text,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            formatPrice(selection.totalPrice),
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: StelliaPalette.pink,
            ),
          ),
        ),
      ],
    );
  }
}
