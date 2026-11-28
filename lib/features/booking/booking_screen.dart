import 'package:material_ui/material_ui.dart';

import '../seating/seat_selection_controller.dart';
import 'booking.dart';
import 'ticket_format.dart';

Future<Booking?> showBookingConfirmation(
  BuildContext context,
  SeatSelectionController selection,
) => showDialog<Booking>(
  context: context,
  barrierDismissible: false,
  builder: (context) => _BookingConfirmation(selection: selection),
);

class _BookingConfirmation extends StatefulWidget {
  const _BookingConfirmation({required this.selection});

  final SeatSelectionController selection;

  @override
  State<_BookingConfirmation> createState() => _BookingConfirmationState();
}

class _BookingConfirmationState extends State<_BookingConfirmation> {
  bool _submitting = false;
  String? _error;

  Future<void> _confirm() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final booking = await widget.selection.bookSelected();
      if (mounted) Navigator.pop(context, booking);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error is BookingConflict
            ? 'Số vé còn lại đã thay đổi. Hãy kiểm tra lại giỏ vé.'
            : 'Không thể lưu vé. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        title: const Text('Xác nhận đặt vé'),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final ticket in selection.pendingTickets)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${_title(ticket, selection)}\n${_details(ticket)}',
                ),
              ),
            Text(
              'Tổng cộng ${formatPrice(selection.totalPrice)}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (_error case final String error)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _submitting ? null : () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: _submitting ? null : _confirm,
            child: Text(_submitting ? 'Đang lưu…' : 'Xác nhận'),
          ),
        ],
      ),
    );
  }
}

Future<bool?> showBookingSuccess(
  BuildContext context,
  Booking booking,
) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    icon: const Icon(Icons.check_circle_outline),
    title: const Text('Đặt vé thành công'),
    content: Text(
      '${booking.id}\n${booking.ticketCount} vé · ${formatPrice(booking.total)}',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Đóng'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Xem vé của tôi'),
      ),
    ],
  ),
);

class MyTicketsScreen extends StatelessWidget {
  const MyTicketsScreen({required this.selection, super.key});

  final SeatSelectionController selection;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Vé của tôi')),
    body: ListenableBuilder(
      listenable: selection,
      builder: (context, _) {
        if (selection.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (selection.storageError case final String error) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: selection.loadBookings,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          );
        }
        return _history(context);
      },
    ),
  );

  Widget _history(BuildContext context) {
    final bookings = selection.bookings;
    return bookings.isEmpty
        ? const Center(child: Text('Bạn chưa có vé nào'))
        : Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final booking in bookings.reversed)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                            child: Text(
                              '${booking.id}\n${formatBookingTime(booking.timestamp)} · ${formatPrice(booking.total)}',
                            ),
                          ),
                          for (final (index, ticket) in booking.tickets.indexed)
                            ListTile(
                              key: ticket is NumberedTicket
                                  ? ValueKey('purchased-${ticket.targetId}')
                                  : ValueKey(
                                      'purchased-${ticket.targetId}-${booking.id}-$index',
                                    ),
                              title: Text(_title(ticket, selection)),
                              subtitle: Text(_details(ticket)),
                              trailing: const Icon(Icons.my_location),
                              onTap: () =>
                                  Navigator.pop(context, ticket.targetId),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
  }
}

String _title(BookingTicket ticket, SeatSelectionController selection) =>
    switch (ticket) {
      NumberedTicket() => ticket.targetId,
      AdmissionTicket() => selection.sectionOf(ticket.targetId),
    };

String _details(BookingTicket ticket) => switch (ticket) {
  NumberedTicket() => '${ticket.zone.label} · ${formatPrice(ticket.price)}',
  AdmissionTicket() =>
    'Khu đứng tự do · ${ticket.quantity} vé × ${formatPrice(ticket.price)}\n${formatPrice(ticket.subtotal)}',
};
