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

  /// Stable, throttled, tilt-compensated heading stream (0..360° clockwise from North)
  /// using full 3D vector cross-products (no Euler gimbal flips or jitter).
  Stream<double> headingStream() {
    final controller = StreamController<double>.broadcast();
    double ax = 0, ay = 0, az = 9.81;
    double mx = 0, my = 0, mz = 0;
    bool hasAccel = false;
    bool hasMag = false;
    double smoothedHeading = 0;
    bool hasHeading = false;
    DateTime lastEmit = DateTime.fromMillisecondsSinceEpoch(0);

    StreamSubscription? accelSub;
    StreamSubscription? magSub;

    void tryEmit() {
      if (!hasAccel || !hasMag || controller.isClosed) return;
      final now = DateTime.now();
      if (now.difference(lastEmit).inMilliseconds < 65) return;

      // Cross product H = M x G (East vector)
      var hx = my * az - mz * ay;
      var hy = mz * ax - mx * az;
      var hz = mx * ay - my * ax;
      final normH = math.sqrt(hx * hx + hy * hy + hz * hz);
      if (normH < 0.1) return;
      hx /= normH;
      hy /= normH;
      hz /= normH;

      final normA = math.sqrt(ax * ax + ay * ay + az * az);
      if (normA < 0.1) return;
      final gx = ax / normA;
      final gy = ay / normA;
      final gz = az / normA;

      // Cross product N = G x H (North vector in device coordinates)
      final nx = gy * hz - gz * hy;
      final ny = gz * hx - gx * hz;
      // Heading of phone top (+Y) relative to magnetic North
      var heading = _radToDeg(math.atan2(hy, ny));
      // When phone is held flat facing North, hy ~ 0, ny ~ 1 -> 0°
      if (!heading.isFinite) return;
      // Guard fallback if held nearly vertical using horizontal X/Y projection
      if (ny.abs() < 0.05 && hy.abs() < 0.05) {
        heading = _radToDeg(math.atan2(hx, nx));
      }
      heading = (heading + 360.0) % 360.0;

      if (!hasHeading) {
        smoothedHeading = heading;
        hasHeading = true;
      } else {
        var delta = heading - smoothedHeading;
        if (delta > 180) delta -= 360;
        if (delta < -180) delta += 360;
        if (delta.abs() < 0.6) return;
        smoothedHeading = (smoothedHeading + delta * 0.16 + 360.0) % 360.0;
      }

      lastEmit = now;
      controller.add(smoothedHeading);
    }

    controller.onListen = () {
      accelSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          const alpha = 0.18;
          if (!hasAccel) {
            ax = e.x;
            ay = e.y;
            az = e.z;
            hasAccel = true;
          } else {
            ax += alpha * (e.x - ax);
            ay += alpha * (e.y - ay);
            az += alpha * (e.z - az);
          }
        },
        onError: (err) {
          if (!controller.isClosed) controller.addError(err);
        },
      );

      magSub = magnetometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          const alpha = 0.18;
          if (!hasMag) {
            mx = e.x;
            my = e.y;
            mz = e.z;
            hasMag = true;
          } else {
            mx += alpha * (e.x - mx);
            my += alpha * (e.y - my);
            mz += alpha * (e.z - mz);
          }
          tryEmit();
        },
        onError: (err) {
          if (!controller.isClosed) controller.addError(err);
        },
      );
    };

    controller.onCancel = () {
      accelSub?.cancel();
      magSub?.cancel();
    };

    return controller.stream;
  }
}
