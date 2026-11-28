import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../booking/ticket_format.dart';
import 'data/venue.dart';
import 'seat_selection_controller.dart';

Future<void> showAdmissionEditor(
  BuildContext context,
  SeatSelectionController selection,
  AdmissionZone zone,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 460),
  backgroundColor: Colors.transparent,
  builder: (context) => _QuantityEditor(selection: selection, zone: zone),
);

class _QuantityEditor extends StatefulWidget {
  const _QuantityEditor({required this.selection, required this.zone});

  final SeatSelectionController selection;
  final AdmissionZone zone;

  @override
  State<_QuantityEditor> createState() => _QuantityEditorState();
}

class _QuantityEditorState extends State<_QuantityEditor> {
  late int _quantity = widget.selection.quantityFor(widget.zone);
  bool _error = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.selection,
    builder: (context, _) {
      final zone = widget.zone;
      final selection = widget.selection;
      final maximum = selection.maxQuantity(zone);
      return StelliaSurface(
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
                      child: Text(zone.section, style: StelliaType.title(37)),
                    ),
                    IconButton(
                      tooltip: 'Đóng chọn số lượng',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const Text('Khu đứng tự do', style: StelliaType.caption),
                const SizedBox(height: 6),
                Text(
                  zone.zone.description,
                  style: const TextStyle(
                    color: StelliaPalette.secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                StelliaSurface(
                  radius: 13,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 13,
                      runSpacing: 7,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          '${formatPrice(zone.zone.price)} / vé',
                          style: const TextStyle(
                            color: StelliaPalette.pink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${selection.remaining(zone)} / ${zone.capacity} vé còn',
                          style: const TextStyle(
                            color: StelliaPalette.moonlight,
                          ),
                        ),
                        Text(
                          zone.zone.entrance,
                          style: const TextStyle(
                            color: StelliaPalette.secondaryText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Số lượng vé',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    _Stepper(
                      label: 'Giảm số vé',
                      icon: Icons.remove,
                      onTap: _quantity == 0
                          ? null
                          : () => setState(() => _quantity--),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '$_quantity',
                        textAlign: TextAlign.center,
                        key: const ValueKey('admission-quantity'),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _Stepper(
                      label: 'Tăng số vé',
                      icon: Icons.add,
                      onTap: _quantity >= maximum
                          ? null
                          : () => setState(() => _quantity++),
                    ),
                  ],
                ),
                Text(
                  'Tối đa $maximum vé cho khu này',
                  style: const TextStyle(
                    color: StelliaPalette.secondaryText,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    const Expanded(child: Text('Tạm tính')),
                    Text(
                      formatPrice(_quantity * zone.zone.price),
                      style: const TextStyle(
                        color: StelliaPalette.pink,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (_error)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Số vé có thể chọn vừa thay đổi.'),
                  ),
                const SizedBox(height: 10),
                StelliaAction(
                  label: _quantity == 0 && selection.quantityFor(zone) > 0
                      ? 'Bỏ chọn khu'
                      : 'Lưu số lượng',
                  onPressed: _quantity > maximum || selection.saving
                      ? null
                      : () {
                          if (selection.setQuantity(zone, _quantity)) {
                            Navigator.pop(context);
                          } else {
                            setState(() => _error = true);
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton.outlined(
    tooltip: label,
    onPressed: onTap,
    icon: Icon(icon, size: 19),
    style: IconButton.styleFrom(
      foregroundColor: StelliaPalette.text,
      backgroundColor: const Color(0xFF302945),
      disabledBackgroundColor: const Color(0xFF1E2034),
      side: const BorderSide(color: StelliaPalette.border),
      minimumSize: const Size.square(44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
    ),
  );
}
