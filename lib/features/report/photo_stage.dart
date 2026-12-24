import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme.dart';

class PhotoStage extends StatelessWidget {
  const PhotoStage({
    super.key,
    required this.preview,
    required this.loading,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? preview;
  final bool loading;
  final ValueChanged<ImageSource>? onPick;
  final VoidCallback? onRemove;

  void _tips(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Before you snap'),
        content: const Text(
          'Use a JPEG of dry, staged props. Leave faces, addresses and plates out of the shot. '
          'Choose a public demo spot or use the sample pin.\n\n'
          'You can report from indoors using Gallery. Wait for the demo reviewer before starting work.',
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

  @override
  Widget build(BuildContext context) {
    final bytes = preview;
    final camera = bytes == null ? 'Camera' : 'Retake';
    return Material(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (bytes == null)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 4),
              child: Column(
                children: [
                  Icon(
                    Icons.center_focus_strong_rounded,
                    color: Colors.white70,
                    size: 42,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Frame the staged items only.\nKeep people and private details out.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
              ),
            )
          else
            Image.memory(
              bytes,
              width: double.infinity,
              height: 184,
              fit: BoxFit.contain,
              semanticLabel: 'Report photo preview',
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: loading
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      semanticsLabel: 'Preparing photo',
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: _SourceButton(
                          label: 'Gallery',
                          onTap: onPick == null
                              ? null
                              : () => onPick!(ImageSource.gallery),
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _SourceButton(
                          label: camera,
                          onTap: onPick == null
                              ? null
                              : () => onPick!(ImageSource.camera),
                          icon: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                            child: const CircleAvatar(
                              radius: 25,
                              backgroundColor: Colors.white,
                              child: Icon(
                                Icons.photo_camera_rounded,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _SourceButton(
                          label: bytes == null ? 'Tips' : 'Remove',
                          onTap:
                              bytes == null ? () => _tips(context) : onRemove,
                          icon: Icon(
                            bytes == null
                                ? Icons.lightbulb_outline
                                : Icons.delete_outline,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            SizedBox(height: 64, child: Center(child: icon)),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
