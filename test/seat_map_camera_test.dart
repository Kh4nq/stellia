import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/map/seat_map_camera.dart';
import 'package:stellia/features/seating/map/seat_map_hit_test.dart';

void main() {
  const viewport = Size(360, 423);
  final venue = mockVenue;
  final seat = venue.positions.firstWhere((seat) => seat.id == 'VIP-A-B05');
  late SeatMapCamera camera;

  setUp(() => camera = SeatMapCamera(venue.size));
  tearDown(() => camera.dispose());

  test(
    'Fit centers the venue in different viewports and round-trips world points',
    () {
      for (final size in [const Size(520, 400), const Size(280, 560)]) {
        final fit = camera.transformFor(size);
        expect(
          fit.worldToViewport(venue.size.center(Offset.zero)),
          offsetMoreOrLessEquals(size.center(Offset.zero)),
        );
        expect(fit.origin.dx, greaterThanOrEqualTo(0));
        expect(fit.origin.dy, greaterThanOrEqualTo(0));
        expect(
          size.width - venue.size.width * fit.scale,
          closeTo(2 * fit.origin.dx, 1e-8),
        );
        expect(
          size.height - venue.size.height * fit.scale,
          closeTo(2 * fit.origin.dy, 1e-8),
        );

        final focus = size.center(Offset.zero);
        camera.moveFocalPoint(
          size,
          focus,
          focus + const Offset(15, 20),
          scaleBy: 2.5,
        );
        final transformed = camera.transformFor(size);
        expect(
          transformed.viewportToWorld(
            transformed.worldToViewport(seat.bounds.center),
          ),
          offsetMoreOrLessEquals(seat.bounds.center),
        );
        camera.setPose(venue.size.center(Offset.zero), 1);
      }
    },
  );

  test(
    'Zoom and an advancing midpoint preserve the world point under the focus',
    () {
      const previous = Offset(130, 160);
      const next = Offset(154, 174);
      final world = camera.transformFor(viewport).viewportToWorld(previous);
      camera.moveFocalPoint(viewport, previous, next, scaleBy: 2.3);
      expect(
        camera.transformFor(viewport).worldToViewport(world),
        offsetMoreOrLessEquals(next),
      );
      expect(camera.zoom, 2.3);
    },
  );

  test('Default fit requires both the scale and origin to match within tolerance', () {
    // A large viewport isolates origin movement even when scale barely changes.
    const large = Size(360000, 423000);
    const nearFit = 1.0000005;
    final center = venue.size.center(Offset.zero);
    expect(camera.isAtFit(large), isTrue);
    camera.setPose(center / nearFit, nearFit);
    expect(camera.isAtFit(large), isTrue);
    camera.setPose(center, nearFit);
    expect(camera.isAtFit(large), isFalse);

    const zoomed = 1.01;
    camera.setPose(center / zoomed, zoomed);
    expect(
      camera.transformFor(viewport).origin,
      offsetMoreOrLessEquals(Offset.zero),
    );
    expect(camera.isAtFit(viewport), isFalse);
  });

  test(
    'Zoom saturates and panning keeps the venue visible in both directions',
    () {
      final center = viewport.center(Offset.zero);
      camera.moveFocalPoint(viewport, center, center, scaleBy: 20);
      expect(camera.zoom, SeatMapCamera.maxZoom);
      camera.moveFocalPoint(
        viewport,
        center,
        center + const Offset(9000, 9000),
      );
      expect(camera.transformFor(viewport).origin, Offset.zero);
      camera.moveFocalPoint(
        viewport,
        center,
        center - const Offset(9000, 9000),
      );
      final opposite = Offset(viewport.width * -4, viewport.height * -4);
      expect(camera.transformFor(viewport).origin, opposite);
      camera.moveFocalPoint(viewport, center, center, scaleBy: 0.001);
      expect(camera.zoom, SeatMapCamera.minZoom);
      expect(camera.transformFor(viewport).origin, Offset.zero);
    },
  );

  test('Default hit-testing follows rotated chair corners, floor polygons and empty space', () {
    final transform = camera.transformFor(const Size(440, 423));
    ArenaTarget? hit(Offset world) =>
        hitTestPosition(venue, transform, transform.worldToViewport(world));
    final side = venue.byId['VIP-A-C03']! as SeatPosition;
    expect(hit(side.anchor), same(side));
    expect(
      hit(side.toWorld(Offset(side.localShape.left + .05, 0))),
      same(side),
    );
    expect(hit(side.toWorld(Offset(side.localShape.left - .05, 0))), isNull);
    expect(
      hit(
        side.toWorld(
          side.localShape.outerRect.topLeft + const Offset(.05, .05),
        ),
      ),
      isNull,
    );
    final standing = venue.admissions.first;
    final bench = venue.byId['STANDARD-A-C03']! as SeatPosition;
    expect(hit(bench.anchor), same(bench));
    expect(
      hit(bench.bounds.bottomRight - const Offset(.02, .02)),
      isNot(same(bench)),
    );
    expect(hit(standing.anchor), same(standing));
    expect(hit(standing.bounds.topLeft + const Offset(0.25, 0.25)), isNull);
    expect(hit(venue.satelliteStage.center), isNull);
    expect(hitTestPosition(venue, transform, const Offset(10, 150)), isNull);
  });

  test('Hits stay aligned after zoom, subsequent pan, and a second zoom', () {
    final focus = viewport.center(Offset.zero);
    void expectSeatAt(Offset expectedPoint) {
      final transform = camera.transformFor(viewport);
      expect(
        transform.worldToViewport(seat.bounds.center),
        offsetMoreOrLessEquals(expectedPoint),
      );
      expect(hitTestPosition(venue, transform, expectedPoint), same(seat));
    }

    final world = seat.bounds.center;
    camera.moveFocalPoint(viewport, focus, focus, scaleBy: 1.7);
    final zoomedPoint = focus + (world - focus) * 1.7;
    expectSeatAt(zoomedPoint);

    const pan = Offset(27, -31);
    camera.moveFocalPoint(viewport, focus, focus + pan);
    final pannedPoint = zoomedPoint + pan;
    expectSeatAt(pannedPoint);

    camera.moveFocalPoint(viewport, pannedPoint, pannedPoint, scaleBy: 1.35);
    expectSeatAt(pannedPoint);
  });

  test('Admission and grandstand hit areas survive zoom, pan and a viewport resize', () {
    for (final size in [viewport, const Size(612, 340)]) {
      for (final target in [
        venue.admissions.first,
        venue.byId['STANDARD-B-C03']!,
      ]) {
        camera.setPose(target.anchor, 2.2);
        final focus = camera.transformFor(size).worldToViewport(target.anchor);
        camera.moveFocalPoint(size, focus, focus + const Offset(8, -6));
        final projected = camera
            .transformFor(size)
            .worldToViewport(target.anchor);
        expect(
          hitTestPosition(venue, camera.transformFor(size), projected),
          same(target),
        );
      }
    }
  });
}
