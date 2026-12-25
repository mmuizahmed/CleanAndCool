import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme.dart';
import '../../core/volunteer_avatar.dart';

/// Photo options while the system picker is opening or no image is selected.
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
          'Photograph dry, staged props. Keep faces, plates and addresses out of the shot.\n\n'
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

  Widget _header(BuildContext context) => Row(
        children: [
          IconButton(
            tooltip: 'View profile',
            onPressed: onProfile,
            padding: EdgeInsets.zero,
            icon: VolunteerAvatar(userId: userId, size: 44),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'SaafCircle',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Mission history',
            onPressed: onMissions,
            color: Colors.white,
            icon: const Icon(Icons.history_rounded, size: 26),
          ),
          IconButton(
            tooltip: 'Quick tips',
            onPressed: () => _tips(context),
            color: AppColors.saffron,
            icon: const Icon(Icons.lightbulb_outline_rounded, size: 26),
          ),
        ],
      );

  Widget _prompt() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 42,
              backgroundColor: Color(0x1adaff00),
              child: Icon(Icons.add_a_photo_outlined,
                  color: AppColors.saffron, size: 40),
            ),
            const SizedBox(height: 18),
            const Text(
              'Add a before photo',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                height: 1.15,
                fontWeight: FontWeight.w900,
                letterSpacing: -.6,
              ),
            ),
            const SizedBox(height: 8),
            if (error == null)
              const Text(
                'Use the camera or choose a photo from your gallery. Keep people out of frame.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 15),
              )
            else
              Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: Color(0xffffb9a5), fontSize: 16),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pick = loading ? null : onPick;
    final camera = pick == null ? null : () => pick(ImageSource.camera);
    return Material(
      color: const Color(0xff08160f),
      child: Ink(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.35),
            radius: .9,
            colors: [Color(0xff1d422c), Color(0xff08160f)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _header(context),
              _prompt(),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: onPin,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white10,
                      side: const BorderSide(color: Colors.white24),
                    ),
                    icon: const Icon(Icons.location_on, size: 19),
                    label: Text(pin, textAlign: TextAlign.center),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _mode('Report', onPin, active: true),
                      _mode('Before', camera),
                      _mode('After', onAfter),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CaptureButton(
                        label: 'Gallery',
                        onTap: pick == null
                            ? null
                            : () => pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined,
                            size: 32, color: Colors.white),
                      ),
                      _CaptureButton(
                        label: 'Camera',
                        onTap: camera,
                        icon: Tooltip(
                          message: 'Take a photo',
                          child: CircleAvatar(
                            backgroundColor: AppColors.saffron,
                            radius: 36,
                            child: loading
                                ? const CircularProgressIndicator(
                                    color: AppColors.ink)
                                : const Icon(Icons.camera_alt_rounded,
                                    size: 34, color: AppColors.ink),
                          ),
                        ),
                      ),
                      _CaptureButton(
                        label: 'Details',
                        onTap: onPin,
                        icon: const Icon(
                            Icons.keyboard_double_arrow_down_rounded,
                            size: 34,
                            color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mode(String label, VoidCallback? action, {bool active = false}) =>
      TextButton(
        onPressed: action,
        style: TextButton.styleFrom(
          foregroundColor: active ? AppColors.saffron : Colors.white,
          backgroundColor:
              active ? const Color(0x1adaff00) : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        child: Text(label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton(
      {required this.label, required this.icon, required this.onTap});
  final String label;
  final Widget icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          button: true,
          enabled: onTap != null,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Column(
              children: [
                SizedBox(height: 78, child: Center(child: icon)),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    )),
              ],
            ),
          ),
        ),
      );
}
