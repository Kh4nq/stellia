import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design/stellia_style.dart';
import '../../booking/ticket_format.dart';
import '../data/venue.dart';
import '../seat_selection_controller.dart';

class SeatInfoBubble extends StatelessWidget {
  const SeatInfoBubble({
    required this.position,
    required this.selection,
    required this.viewport,
    required this.seat,
    this.anchor,
    this.avoid,
    super.key,
  });

  final ArenaTarget position;
  final SeatSelectionController selection;
  final Rect viewport;
  final Rect seat;
  final Offset? anchor;
  final Rect? avoid;

  @override
  Widget build(BuildContext context) {
    final (title, category, status, note) = switch (position) {
      final SeatPosition chair => (
        chair.id,
        '${chair.section} · ${chair.zone.label}',
        switch (selection.availabilityOf(chair)) {
          SeatAvailability.locked => 'Bị khóa',
          SeatAvailability.booked =>
            selection.isPurchased(chair.id) ? 'Đã đặt · Vé của bạn' : 'Đã đặt',
          SeatAvailability.available =>
            selection.selectedIds.contains(chair.id)
                ? 'Đang chọn'
                : 'Còn trống',
        },
        null,
      ),
      final AdmissionZone zone => (
        zone.section,
        'Khu đứng tự do · ${zone.zone.entrance}',
        !selection.ready
            ? 'Chưa tải vé'
            : zone.locked
            ? 'Bị khóa'
            : selection.remaining(zone) == 0
            ? (selection.quantityFor(zone) > 0
                  ? 'Đã chọn hết vé còn lại'
                  : 'Hết vé')
            : '${selection.remaining(zone)} / ${zone.capacity} vé còn',
        [
          if (selection.quantityFor(zone) > 0)
            '${selection.quantityFor(zone)} vé đang chọn',
          if (selection.ownedQuantity(zone) > 0)
            '${selection.ownedQuantity(zone)} vé của bạn',
        ].join(' · '),
      ),
    };
    return _SeatInfoLayout(
      viewport: viewport,
      seat: seat,
      anchor: anchor,
      avoid: avoid,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 210),
          child: Semantics(
            liveRegion: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: StelliaPalette.panel,
                border: Border.all(color: const Color(0xFF635578)),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(fontSize: 11, height: 1.25),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(category),
                      Text(
                        '${formatPrice(position.zone.price)} · $status',
                        style: const TextStyle(
                          color: StelliaPalette.secondaryText,
                        ),
                      ),
                      if (note != null && note.isNotEmpty)
                        Text(
                          note,
                          style: const TextStyle(color: StelliaPalette.owned),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SeatInfoLayout extends SingleChildRenderObjectWidget {
  const _SeatInfoLayout({
    required this.viewport,
    required this.seat,
    required this.anchor,
    required this.avoid,
    required super.child,
  });

  final Rect viewport;
  final Rect seat;
  final Offset? anchor;
  final Rect? avoid;

  @override
  _RenderSeatInfoLayout createRenderObject(BuildContext context) =>
      _RenderSeatInfoLayout(viewport, seat, anchor, avoid);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSeatInfoLayout renderObject,
  ) => renderObject.updateAnchor(viewport, seat, anchor, avoid);
}

enum _Side { above, below, left, right }

class _RenderSeatInfoLayout extends RenderShiftedBox {
  _RenderSeatInfoLayout(this._viewport, this._seat, this._anchor, this._avoid)
    : super(null);

  static const _gap = 9.0;
  final _arrow = Path();
  final _arrowPaint = Paint()..color = StelliaPalette.panel;
  Rect _viewport;
  Rect _seat;
  Offset? _anchor;
  Rect? _avoid;

  void updateAnchor(Rect viewport, Rect seat, Offset? anchor, Rect? avoid) {
    if (_viewport == viewport &&
        _seat == seat &&
        _anchor == anchor &&
        _avoid == avoid) {
      return;
    }
    _viewport = viewport;
    _seat = seat;
    _anchor = anchor;
    _avoid = avoid;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    _arrow.reset();
    final card = child!;
    final bounds = _viewport.deflate(5);
    final visibleSeat = _seat.intersect(_viewport);
    final target = _anchor != null && visibleSeat.contains(_anchor!)
        ? _anchor!
        : visibleSeat.center;
    final preferAbove = target.dy < bounds.center.dy;
    final preferLeft = target.dx > bounds.center.dx;
    final candidates = [
      if (preferAbove) _Side.above else _Side.below,
      if (preferAbove) _Side.below else _Side.above,
      if (preferLeft) _Side.left else _Side.right,
      if (preferLeft) _Side.right else _Side.left,
    ];
    final preferred = card.getDryLayout(const BoxConstraints());
    Rect space = Rect.zero;
    var side = candidates.first;
    var bestScale = 0.0;
    for (final candidate in candidates) {
      var available = switch (candidate) {
        _Side.above => Rect.fromLTRB(
          bounds.left,
          bounds.top,
          bounds.right,
          _seat.top - _gap,
        ),
        _Side.below => Rect.fromLTRB(
          bounds.left,
          _seat.bottom + _gap,
          bounds.right,
          bounds.bottom,
        ),
        _Side.left => Rect.fromLTRB(
          bounds.left,
          bounds.top,
          _seat.left - _gap,
          bounds.bottom,
        ),
        _Side.right => Rect.fromLTRB(
          _seat.right + _gap,
          bounds.top,
          bounds.right,
          bounds.bottom,
        ),
      };
      if (_avoid case final avoid? when avoid.overlaps(available)) {
        final above = Rect.fromLTRB(
          available.left,
          available.top,
          available.right,
          avoid.top,
        );
        final left = Rect.fromLTRB(
          available.left,
          available.top,
          avoid.left,
          available.bottom,
        );
        double fit(Rect area) => math.min(
          area.width / preferred.width,
          area.height / preferred.height,
        );
        available = fit(above) > fit(left) ? above : left;
      }
      if (available.isEmpty) continue;
      final scale = math.min(
        available.width / preferred.width,
        available.height / preferred.height,
      );
      if (scale <= bestScale) continue;
      space = available;
      side = candidate;
      bestScale = scale;
      if (scale >= 1) break;
    }
    card.layout(BoxConstraints.loose(space.size), parentUsesSize: true);
    final data = card.parentData! as BoxParentData;
    final width = card.size.width;
    final height = card.size.height;
    final x = (target.dx - width / 2).clamp(space.left, space.right - width);
    final y = (target.dy - height / 2).clamp(space.top, space.bottom - height);
    data.offset = switch (side) {
      _Side.above => Offset(x, space.bottom - height),
      _Side.below => Offset(x, space.top),
      _Side.left => Offset(space.right - width, y),
      _Side.right => Offset(space.left, y),
    };
    if (!card.size.isEmpty) _pointAt(side, data.offset & card.size, target);
  }

  void _pointAt(_Side side, Rect card, Offset target) {
    final vertical = side == _Side.above || side == _Side.below;
    final start = vertical ? card.left : card.top;
    final end = vertical ? card.right : card.bottom;
    final cross = vertical ? target.dx : target.dy;
    final inset = math.min(10.0, (end - start) / 2);
    final base = cross.clamp(start + inset, end - inset);
    final tip = cross.clamp(base - inset, base + inset);
    final half = math.min(5.0, inset);
    final edge = switch (side) {
      _Side.above => card.bottom,
      _Side.below => card.top,
      _Side.left => card.right,
      _Side.right => card.left,
    };
    final direction = side == _Side.above || side == _Side.left ? 1 : -1;
    Offset point(double along, double across) =>
        vertical ? Offset(along, across) : Offset(across, along);
    final a = point(base - half, edge - direction);
    final b = point(tip, edge + direction * 6);
    final c = point(base + half, edge - direction);
    _arrow
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..close();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    context.canvas
      ..save()
      ..translate(offset.dx, offset.dy)
      ..drawPath(_arrow, _arrowPaint)
      ..restore();
  }
}
