import 'package:material_ui/material_ui.dart';

import '../booking/ticket_format.dart';
import 'map/seat_map_painter.dart';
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
    constraints: const BoxConstraints(maxWidth: 440),
    backgroundColor: SeatMapColors.panel,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.52,
      minChildSize: 0.27,
      maxChildSize: 0.66,
      snap: true,
      snapSizes: const [0.52],
      builder: (context, scrollController) => ListenableBuilder(
        listenable: selection,
        builder: (context, _) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                children: [
                  const Center(child: _SheetGrip()),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Vé đã chọn',
                          style: TextStyle(fontSize: 22),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Thu gọn vé',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.keyboard_arrow_down),
                      ),
                    ],
                  ),
                  _TicketTotals(selection: selection),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: selection.selectedIds.isEmpty
                          ? null
                          : selection.clear,
                      child: const Text('Bỏ chọn tất cả'),
                    ),
                  ),
                  for (final seat in selection.selectedPositions)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        key: ValueKey('selected-${seat.id}'),
                        onTap: () {
                          locateRoute = ModalRoute.of<TicketSheetResult>(
                            context,
                          );
                          Navigator.pop(context, (
                            seatId: seat.id,
                            checkout: false,
                          ));
                        },
                        title: Text(seat.id),
                        subtitle: Text(
                          '${selection.sectionOf(seat.id)} · ${seat.zone.label}\n${formatPrice(seat.zone.price)}',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip: 'Bỏ ${seat.id}',
                          icon: const Icon(Icons.close),
                          onPressed: () => selection.remove(seat.id),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: selection.selectedIds.isEmpty
                        ? null
                        : () => Navigator.pop<TicketSheetResult>(context, (
                            seatId: null,
                            checkout: true,
                          )),
                    child: const Text('Tiếp tục đặt vé'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await locateRoute?.completed;
  return result;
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
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: SeatMapColors.panel,
            border: Border.all(color: SeatMapColors.border),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: _SheetGrip()),
                const SizedBox(height: 10),
                const Text(
                  'VỊ TRÍ CỦA BẠN',
                  style: TextStyle(fontSize: 11, color: SeatMapColors.lavender),
                ),
                const SizedBox(height: 5),
                _TicketTotals(selection: selection),
                const SizedBox(height: 12),
                if (!selection.ready && !selection.loading)
                  OutlinedButton(
                    onPressed: selection.loadBookings,
                    child: const Text('Thử tải lại vé'),
                  )
                else
                  FilledButton(
                    onPressed: selection.selectedIds.isEmpty
                        ? null
                        : widget.onExpand,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      disabledBackgroundColor: const Color(0xFF817AA7),
                      disabledForegroundColor: const Color(0xFF16182B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      selection.loading
                          ? 'Đang tải vé…'
                          : selection.selectedIds.isEmpty
                          ? 'Chọn vị trí trên sơ đồ'
                          : 'Xem vé đã chọn',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
          ),
        ),
        Text(
          formatPrice(selection.totalPrice),
          style: const TextStyle(color: SeatMapColors.pink),
        ),
      ],
    );
  }
}

class _SheetGrip extends StatelessWidget {
  const _SheetGrip();

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 4,
    decoration: BoxDecoration(
      color: SeatMapColors.border,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
