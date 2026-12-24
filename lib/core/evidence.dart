import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Keep even the local copy free of EXIF, embedded thumbnails and GPS.
Future<String?> pickEvidence(ImageSource source) async {
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 88,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    if (await file.length() > 8 * 1024 * 1024) {
      throw StateError('Choose a smaller JPEG (up to 8 MB).');
    }
    return await compute(prepareEvidence, await file.readAsBytes());
  } on StateError {
    rethrow;
  } catch (_) {
    throw StateError(
        'Photo unavailable. Check permission or try a JPEG from the gallery.');
  }
}

String prepareEvidence(Uint8List bytes, {bool crop = false}) {
  try {
    final decoder = img.JpegDecoder();
    final info = decoder.startDecode(bytes);
    if (info != null && info.width * info.height <= 12000000) {
      final frame = decoder.decodeFrame(0);
      if (frame != null) {
        var photo = img.bakeOrientation(frame);
        if (crop) {
          final side =
              (photo.width < photo.height ? photo.width : photo.height);
          photo = img.copyCrop(photo,
              x: (photo.width - side) ~/ 2,
              y: (photo.height - side) ~/ 2,
              width: side,
              height: side);
        }
        if (photo.width > 800 || photo.height > 800) {
          photo = photo.width > photo.height
              ? img.copyResize(photo, width: 800)
              : img.copyResize(photo, height: 800);
        }
        // A fresh RGB buffer carries only pixels, including for unscaled sources.
        final pixels = img.Image(width: photo.width, height: photo.height);
        img.compositeImage(pixels, photo, blend: img.BlendMode.direct);
        for (final quality in [82, 65, 45, 30]) {
          final jpeg = img.encodeJpg(pixels, quality: quality);
          if (jpeg.length <= 150000) return base64Encode(jpeg);
        }
      }
    }
  } catch (_) {
    // Invalid or unsupported source. Never fall back to the original bytes.
  }
  throw StateError(
      'Choose a valid JPEG up to 12 megapixels. Try a smaller photo.');
}

Future<String> cropEvidence(String photo) => compute(_crop, photo);

String _crop(String photo) => prepareEvidence(base64Decode(photo), crop: true);
