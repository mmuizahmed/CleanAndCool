import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme.dart';
import '../../core/volunteer_avatar.dart';

/// The sample is a framing guide only. Evidence always comes from the picker.
class CameraPreview extends StatelessWidget {
  const CameraPreview({
    super.key,
    required this.userId,
    required this.pin,
    required this.onPick,
    required this.onPin,
    required this.onProfile,
    required this.onMissions,
    required this.onAfter,
    required this.loading,
    required this.error,
  });

  final String userId;
  final String pin;
  final ValueChanged<ImageSource>? onPick;
  final VoidCallback onPin;
  final VoidCallback onProfile;
  final VoidCallback onMissions;
  final VoidCallback onAfter;
  final bool loading;
  final String? error;

  void _tips(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Quick tips'),
        content: const Text(
          'The park is a demo preview. Use Camera or Gallery for your own before photo. '
          'Frame dry, staged props only. Keep faces, plates and addresses out of the shot.\n\n'
          'Confirm a public demo location and submit for human review. '
          'The mission lead can add an after photo in Missions.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _tool(String label, IconData icon, VoidCallback? action) => IconButton(
        tooltip: label,
        onPressed: action,
        style: IconButton.styleFrom(
          minimumSize: const Size.square(48),
          foregroundColor: Colors.white,
          backgroundColor: Colors.black54,
          side: const BorderSide(color: Colors.white38),
        ),
        icon: Icon(icon, size: 26),
      );

  @override
  Widget build(BuildContext context) {
    final camera = onPick == null ? null : () => onPick!(ImageSource.camera);
    return Material(
      color: const Color(0xff031009),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(
            alignment: Alignment.topCenter,
            heightFactor: .91,
            child: Image.asset('lib/core/art/garden.png',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black45,
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xff031009)
                ],
                stops: [0, .25, .62, .91],
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            right: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'View profile',
                  onPressed: onProfile,
                  padding: EdgeInsets.zero,
                  icon: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Colors.white),
                    child: VolunteerAvatar(userId: userId, size: 48),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Stack(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: 7),
                              child: Text(
                                'SaafCircle',
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 35,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1.5,
                                  height: 1.2,
                                  shadows: [
                                    Shadow(color: Colors.black87, blurRadius: 8)
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                                top: 0,
                                right: 49,
                                child: Icon(Icons.spa_rounded,
                                    color: AppColors.saffron, size: 19)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: const ShapeDecoration(
                            shape: StadiumBorder(), color: Colors.black54),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        child: const Text('Demo preview',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12)),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    _tool('Quick tips', Icons.flash_on_rounded,
                        () => _tips(context)),
                    const SizedBox(height: 18),
                    _tool('Take a photo', Icons.photo_camera_outlined, camera),
                    const SizedBox(height: 6),
                    _tool('Mission history', Icons.history_rounded, onMissions),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            bottom: 10,
            left: 18,
            right: 18,
            child: Column(
              children: [
                const Expanded(
                  child: IgnorePointer(
                    child: FractionallySizedBox(
                      alignment: Alignment.bottomCenter,
                      widthFactor: .72,
                      heightFactor: .3,
                      child: CustomPaint(painter: _Corners()),
                    ),
                  ),
                ),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                          color: AppColors.alert,
                          borderRadius: BorderRadius.circular(16)),
                      child: Text(error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white)),
                    ),
                  ),
                TextButton.icon(
                  onPressed: onPin,
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    minimumSize: const Size(48, 34),
                    padding:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                  ),
                  icon: const Icon(Icons.location_on, size: 18),
                  label:
                      Text(pin, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                Row(
                  children: [
                    _mode('Report', onPin, active: true),
                    _divider,
                    _mode('Before', camera),
                    _divider,
                    _mode('After', onAfter),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: _CaptureButton(
                        label: 'Gallery',
                        onTap: onPick == null
                            ? null
                            : () => onPick!(ImageSource.gallery),
                        icon: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: Image.asset('lib/core/art/garden.png',
                                width: 42,
                                height: 42,
                                fit: BoxFit.cover,
                                alignment: const Alignment(0, -.65),
                                excludeFromSemantics: true,
                                errorBuilder: (_, __, ___) => const Icon(
                                    Icons.photo_library_outlined,
                                    color: Colors.white,
                                    size: 40)),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _CaptureButton(
                        label: 'Camera',
                        onTap: camera,
                        icon: Container(
                          height: 78,
                          width: 78,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black87,
                            border:
                                Border.all(color: AppColors.saffron, width: 4),
                          ),
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                                shape: BoxShape.circle, color: Colors.white),
                            child: loading
                                ? const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: CircularProgressIndicator())
                                : null,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _CaptureButton(
                        label: 'Details',
                        onTap: onPin,
                        icon: Container(
                          height: 48,
                          width: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black38,
                            border: Border.all(color: Colors.white54, width: 2),
                          ),
                          child: const Icon(
                              Icons.keyboard_double_arrow_down_rounded,
                              size: 32,
                              color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _divider = SizedBox(
      height: 17, child: VerticalDivider(color: Colors.white70, width: 14));

  Widget _mode(String text, VoidCallback? action, {bool active = false}) =>
      Expanded(
        child: TextButton(
          onPressed: action,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            minimumSize: const Size(48, 32),
            backgroundColor: active ? AppColors.saffron : Colors.transparent,
            foregroundColor: active ? AppColors.ink : Colors.white,
          ),
          child: Text(text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                shadows: active
                    ? null
                    : const [Shadow(blurRadius: 6, color: Colors.black)],
              )),
        ),
      );
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton(
      {required this.label, required this.icon, required this.onTap});
  final String label;
  final Widget icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Column(children: [
            SizedBox(height: 78, child: Center(child: icon)),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12)),
          ]),
        ),
      );
}

class _Corners extends CustomPainter {
  const _Corners();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final corner = Path()
      ..moveTo(0, 28)
      ..lineTo(0, 12)
      ..quadraticBezierTo(0, 0, 12, 0)
      ..lineTo(28, 0);
    for (final x in [-1.0, 1.0]) {
      for (final y in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(x < 0 ? size.width : 0, y < 0 ? size.height : 0);
        canvas.scale(x, y);
        canvas.drawPath(corner, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Corners oldDelegate) => false;
}
