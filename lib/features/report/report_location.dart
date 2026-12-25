import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/theme.dart';
import '../../core/venue_map.dart';

typedef Pin = ({double lat, double lng});
const samplePin = (lat: 24.943, lng: 67.045);
const parkPin = (lat: 24.847, lng: 67.033);

Future<Pin> locateDevice() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw StateError(
      'Location is off. Use the sample map or type coordinates.',
    );
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw StateError('GPS access denied. Move the pin or type coordinates.');
  }
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.medium,
      timeLimit: Duration(seconds: 10),
    ),
  );
  return (lat: position.latitude, lng: position.longitude);
}

double? coordinate(String text, double limit) {
  final value = double.tryParse(text.trim());
  if (value == null || !value.isFinite || value.abs() > limit) return null;
  return value;
}

/// This diagram covers just the sample venue. Hide pins outside its bounds.
class SamplePinMap extends StatelessWidget {
  const SamplePinMap(
      {super.key,
      required this.pin,
      required this.onSelect,
      this.center = samplePin});

  final Pin? pin;
  final Pin center;
  final ValueChanged<Pin>? onSelect;
  static const _latitudeSpan = .002;
  static const _longitudeSpan = .004;

  @override
  Widget build(BuildContext context) {
    final point = pin;
    final x =
        point == null ? -1.0 : .5 + (point.lng - center.lng) / _longitudeSpan;
    final y =
        point == null ? -1.0 : .5 - (point.lat - center.lat) / _latitudeSpan;
    final inBounds = x >= 0 && x <= 1 && y >= 0 && y <= 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: 'Use the sample venue pin',
          hint: 'Edit the coordinates below to move it.',
          onTap: onSelect == null ? null : () => onSelect!(center),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 148,
              child: LayoutBuilder(
                builder: (context, bounds) {
                  const margin = 20.0;
                  final width = bounds.maxWidth - margin * 2;
                  final height = bounds.maxHeight - margin * 2;
                  return GestureDetector(
                    excludeFromSemantics: true,
                    behavior: HitTestBehavior.opaque,
                    onTapUp: onSelect == null
                        ? null
                        : (details) {
                            final offset = details.localPosition;
                            final u = ((offset.dx - margin) / width).clamp(
                              0.0,
                              1.0,
                            );
                            final v = ((offset.dy - margin) / height).clamp(
                              0.0,
                              1.0,
                            );
                            onSelect!((
                              lat: center.lat + (.5 - v) * _latitudeSpan,
                              lng: center.lng + (u - .5) * _longitudeSpan,
                            ));
                          },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const VenueMap(),
                        if (inBounds)
                          Positioned(
                            left: x * width,
                            top: y * height,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.ink,
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(7),
                                child: Icon(
                                  Icons.location_on,
                                  color: AppColors.saffron,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          inBounds
              ? 'Sample venue map · Tap to move the pin'
              : 'Pin off map · Tap to choose a sample location',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
