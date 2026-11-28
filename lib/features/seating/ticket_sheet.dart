import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../booking/ticket_format.dart';
import 'arena_controls.dart';
import 'data/venue.dart';
import 'seat_selection_controller.dart';

typedef TicketSheetResult = ({String? seatId, bool checkout});

Future<TicketSheetResult?> showTicketSheet(
  BuildContext context,
  SeatSelectionController selection,
) async {
  ModalRoute<TicketSheetResult>? locateRoute;
  final initialExtent = selection.selectedIds.length > 3 ? 0.54 : 0.46;
  final result = await showModalBottomSheet<TicketSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 480),
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x87080A17),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: initialExtent,
      minChildSize: 0.27,
      maxChildSize: 0.68,
      snap: true,
      snapSizes: [initialExtent],
      builder: (context, scrollController) => StelliaSurface(
        radius: 22,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A233B), Color(0xFF15182B), Color(0xFF141728)],
          stops: [0, 0.56, 1],
        ),
        child: ListenableBuilder(
          listenable: selection,
          builder: (context, _) => Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
                  children: [
                    const Center(child: _SheetGrip()),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Vé đã chọn',
                            style: StelliaType.title(36),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Thu gọn vé',
                          onPressed: () => Navigator.pop(context),
                          color: StelliaPalette.lavender,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        ),
                      ],
                    ),
                    _TicketTotals(selection: selection),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: selection.selectedIds.isEmpty
                            ? null
                            : selection.clear,
                        style: TextButton.styleFrom(
                          foregroundColor: StelliaPalette.pink,
                          textStyle: const TextStyle(fontSize: 11),
                        ),
                        child: const Text('Bỏ chọn tất cả'),
                      ),
                    ),
                    for (final seat in selection.selectedPositions)
                      _TicketTile(
                        tileKey: ValueKey('selected-${seat.id}'),
                        seat: seat,
                        section: selection.sectionOf(seat.id),
                        onRemove: () => selection.remove(seat.id),
                        onLocate: () {
                          locateRoute = ModalRoute.of<TicketSheetResult>(
                            context,
                          );
                          Navigator.pop(context, (
                            seatId: seat.id,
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
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                  child: StelliaAction(
                    label: 'Tiếp tục đặt vé',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: selection.selectedIds.isEmpty
                        ? null
                        : () => Navigator.pop<TicketSheetResult>(context, (
                            seatId: null,
                            checkout: true,
                          )),
                  ),
                ),
              ),
            ],
          ),
        ),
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
    super.key,
  });

  final SeatSelectionController selection;
  final ValueChanged<String> onLocate;
  final bool compact;

  @override
  Widget build(BuildContext context) => StelliaSurface(
    child: ListenableBuilder(
      listenable: selection,
      builder: (context, _) => ListView(
        key: const PageStorageKey('arena-ticket-panel'),
        padding: EdgeInsets.fromLTRB(13, compact ? 11 : 18, 13, 10),
        children: [
          Text(
            'Hẹn giữa những vì sao',
            style: StelliaType.title(compact ? 23 : 37),
          ),
          SizedBox(height: compact ? 9 : 18),
          if (selection.selectedIds.isNotEmpty) ...[
            const Text('Vé đã chọn', style: StelliaType.caption),
            const SizedBox(height: 8),
            for (final seat in selection.selectedPositions)
              _TicketTile(
                tileKey: ValueKey('panel-${seat.id}'),
                seat: seat,
                section: selection.sectionOf(seat.id),
                onRemove: () => selection.remove(seat.id),
                onLocate: () => onLocate(seat.id),
              ),
            SizedBox(height: compact ? 6 : 13),
          ],
          const ArenaLegend(),
        ],
      ),
    ),
  );
}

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
  double _dragDistance = 0;

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _dragDistance = 0,
        onVerticalDragUpdate: (event) =>
            _dragDistance += event.primaryDelta ?? 0,
        onVerticalDragEnd: (event) {
          if (selection.ready &&
              (_dragDistance < -24 || (event.primaryVelocity ?? 0) < -100)) {
            widget.onExpand();
          }
        },
        child: StelliaSurface(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF242139), Color(0xFF181A2E)],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 8, 13, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: _SheetGrip()),
                const SizedBox(height: 7),
                const Text('VỊ TRÍ CỦA BẠN', style: StelliaType.caption),
                const SizedBox(height: 3),
                _TicketTotals(selection: selection),
                const SizedBox(height: 9),
                if (!selection.ready && !selection.loading)
                  OutlinedButton(
                    onPressed: selection.loadBookings,
                    child: const Text('Thử tải lại vé'),
                  )
                else
                  StelliaAction(
                    onPressed: selection.selectedIds.isEmpty
                        ? null
                        : widget.onExpand,
                    icon: Icons.keyboard_arrow_up_rounded,
                    label: selection.loading
                        ? 'Đang tải vé…'
                        : selection.selectedIds.isEmpty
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
    required this.seat,
    required this.section,
    required this.onRemove,
    required this.onLocate,
  });

  final Key tileKey;
  final SeatPosition seat;
  final String section;
  final VoidCallback onRemove;
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Material(
      color: const Color(0xFF22243C),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: const BorderSide(color: StelliaPalette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: tileKey,
        onTap: onLocate,
        dense: true,
        contentPadding: const EdgeInsets.only(left: 10, right: 4),
        minLeadingWidth: 28,
        leading: DecoratedBox(
          decoration: BoxDecoration(
            color: zoneColor(seat.zone).withAlpha(28),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SizedBox.square(
            dimension: 28,
            child: Center(child: ZoneGlyph(seat.zone)),
          ),
        ),
        title: Text(
          seat.id,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: StelliaPalette.text,
          ),
        ),
        subtitle: Text(
          '$section · ${seat.zone.label}\n${formatPrice(seat.zone.price)}',
          style: const TextStyle(
            fontSize: 10,
            color: StelliaPalette.secondaryText,
          ),
        ),
        isThreeLine: true,
        trailing: IconButton(
          tooltip: 'Bỏ ${seat.id}',
          icon: const Icon(Icons.close_rounded, size: 17),
          color: StelliaPalette.pink,
          onPressed: onRemove,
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
    final count = selection.selectedIds.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            count == 0
                ? 'Chưa chọn vị trí'
                : '${count.toString().padLeft(2, '0')} vé đã chọn',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StelliaPalette.text,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          formatPrice(selection.totalPrice),
          style: const TextStyle(
            color: StelliaPalette.pink,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SheetGrip extends StatelessWidget {
  const _SheetGrip();

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 3,
    decoration: BoxDecoration(
      color: const Color(0xFF655B7A),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
