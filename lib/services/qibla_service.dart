import 'dart:async';
import 'dart:math' as math;
import 'package:sensors_plus/sensors_plus.dart';

class QiblaService {
  static const double kaabaLat = 21.422487;
  static const double kaabaLng = 39.826206;

  /// Exact spherical bearing (degrees clockwise from True North) to the Kaaba.
  static double calculateBearing(double lat, double lng) {
    final phi1 = _degToRad(lat);
    final phi2 = _degToRad(kaabaLat);
    final deltaLambda = _degToRad(kaabaLng - lng);

    final y = math.sin(deltaLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);
    final deg = _radToDeg(math.atan2(y, x));
    return (deg + 360.0) % 360.0;
  }

  /// Great-circle distance (km) from given coordinates to the Kaaba.
  static double calculateDistanceKm(double lat, double lng) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(kaabaLat - lat);
    final dLng = _degToRad(kaabaLng - lng);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat)) *
            math.cos(_degToRad(kaabaLat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * math.pi / 180.0;
  static double _radToDeg(double rad) => rad * 180.0 / math.pi;

  /// Smooth low-pass heading stream (0..360°) using `sensors_plus`.
  Stream<double> headingStream() {
    final controller = StreamController<double>.broadcast();
    double ax = 0, ay = 0, az = 9.81;
    double smoothedHeading = 0;
    bool hasHeading = false;

    StreamSubscription? accelSub;
    StreamSubscription? magSub;

    controller.onListen = () {
      accelSub = accelerometerEventStream().listen(
        (e) {
          ax = e.x;
          ay = e.y;
          az = e.z;
        },
        onError: (_) {},
      );

      magSub = magnetometerEventStream().listen(
        (e) {
          final normA = math.sqrt(ax * ax + ay * ay + az * az);
          if (normA < 0.1) return;
          final gax = ax / normA;
          final gay = ay / normA;
          final gaz = az / normA;

          // Compute horizontal plane magnetic heading (tilt-compensated)
          final pitch = math.asin((-gax).clamp(-1.0, 1.0));
          final roll = math.atan2(gay, gaz);

          final mx = e.x * math.cos(pitch) + e.z * math.sin(pitch);
          final my = e.x * math.sin(roll) * math.sin(pitch) +
              e.y * math.cos(roll) -
              e.z * math.sin(roll) * math.cos(pitch);

          var heading = _radToDeg(math.atan2(-my, mx));
          heading = (heading + 360.0) % 360.0;

          if (!hasHeading) {
            smoothedHeading = heading;
            hasHeading = true;
          } else {
            var delta = heading - smoothedHeading;
            if (delta > 180) delta -= 360;
            if (delta < -180) delta += 360;
            smoothedHeading = (smoothedHeading + delta * 0.18 + 360.0) % 360.0;
          }
          if (!controller.isClosed) controller.add(smoothedHeading);
        },
        onError: (_) {},
      );
    };

    controller.onCancel = () {
      accelSub?.cancel();
      magSub?.cancel();
    };

    return controller.stream;
  }
}
