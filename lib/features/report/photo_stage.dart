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

  final Uint8List preview;
  final bool loading;
  final ValueChanged<ImageSource>? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Image.memory(
            preview,
            width: double.infinity,
            height: 230,
            fit: BoxFit.contain,
            semanticLabel: 'Report photo preview',
          ),
          if (loading)
            const LinearProgressIndicator(
              color: AppColors.saffron,
              semanticsLabel: 'Preparing photo',
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                _action('Gallery', Icons.photo_library_outlined,
                    onPick == null ? null : () => onPick!(ImageSource.gallery)),
                _action('Retake', Icons.photo_camera_outlined,
                    onPick == null ? null : () => onPick!(ImageSource.camera)),
                _action('Remove', Icons.delete_outline, onRemove),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _action(String label, IconData icon, VoidCallback? action) =>
      TextButton.icon(
        onPressed: action,
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        icon: Icon(icon, size: 19),
        label: Text(label),
      );
}
