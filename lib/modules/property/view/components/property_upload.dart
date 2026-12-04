import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import 'add_property_panel.dart' show PickedFile;

class PropertyUpload {
  static const int maxPhotos = 20;
  static const int maxBytes = 4 * 1024 * 1024;
  static const int serverMaxBytes = 10 * 1024 * 1024;
  static const int maxPixels = 40 * 1000 * 1000;
  static const List<String> imageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
  ];
  static const List<String> fileExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'pdf',
  ];

  static String _ext(PickedFile file) {
    final name = file.name.contains('.')
        ? file.name.split('.').last.toLowerCase()
        : '';
    final ext = (file.extension ?? name).toLowerCase();
    return ext;
  }

  static List<PickedFile> takePhotoSlots(List<PickedFile> files, int already) {
    final room = maxPhotos - already;
    if (room <= 0) {
      AppToast.error('You can add up to 20 photos.');
      return [];
    }
    if (files.length > room) {
      AppToast.error('You can add up to 20 photos.');
      return files.take(room).toList();
    }
    return files;
  }

  static Future<List<PickedFile>> checkFiles(
    List<PickedFile> files, {
    required bool imagesOnly,
  }) async {
    final allowed = imagesOnly ? imageExtensions : fileExtensions;
    final maxSize = imagesOnly ? maxBytes : serverMaxBytes;
    final ok = <PickedFile>[];
    final badType = <String>[];
    final tooBig = <String>[];
    final tooManyPixels = <String>[];
    for (final file in files) {
      final ext = _ext(file);
      if (!allowed.contains(ext)) {
        badType.add(file.name);
        continue;
      }
      if (file.bytes.length > maxSize) {
        tooBig.add(file.name);
        continue;
      }
      if (ext != 'pdf') {
        final pixels = await _pixelCount(file);
        if (pixels != null && pixels > maxPixels) {
          tooManyPixels.add(file.name);
          continue;
        }
      }
      ok.add(file);
    }
    if (badType.isNotEmpty) {
      AppToast.error(
        imagesOnly
            ? 'Only jpg, jpeg, png, webp and gif images are allowed.'
            : 'Only jpg, jpeg, png, webp, gif and pdf files are allowed.',
      );
    }
    if (tooBig.isNotEmpty) {
      AppToast.error(
        imagesOnly
            ? 'Each image must be 4 MB or less. Too large: ${tooBig.join(', ')}'
            : 'Each file must be 10 MB or less. Too large: ${tooBig.join(', ')}',
      );
    }
    if (tooManyPixels.isNotEmpty) {
      AppToast.error(
        'Each image must be 40 megapixels or less. Too large: ${tooManyPixels.join(', ')}',
      );
    }
    return ok;
  }

  static Future<int?> _pixelCount(PickedFile file) async {
    try {
      final codec = await ui.instantiateImageCodec(file.bytes);
      final frame = await codec.getNextFrame();
      final pixels = frame.image.width * frame.image.height;
      frame.image.dispose();
      return pixels;
    } catch (_) {
      return null;
    }
  }

  static List<PickedFile> withinLimit(List<PickedFile> files) {
    final ok = <PickedFile>[];
    var tooBig = false;
    for (final f in files) {
      if (f.bytes.length > maxBytes) {
        tooBig = true;
      } else {
        ok.add(f);
      }
    }
    if (tooBig) {
      AppToast.error('Maximum allowed file size is 4 MB.');
    }
    return ok;
  }

  static bool _stillProcessing(String message) {
    return message.toLowerCase().contains('still processing');
  }

  static String _errorText(Object error) {
    return '$error'.replaceFirst('Exception: ', '').trim();
  }

  static String failureText(String name, String error) {
    final clean = error.replaceFirst('Exception: ', '').trim();
    final generic = clean.isEmpty || clean.toLowerCase() == 'upload failed';
    if (generic) {
      return '$name could not be uploaded.\n\nDo you want to try again?';
    }
    return '$name could not be uploaded.\n$clean\n\nDo you want to try again?';
  }

  static Future<bool> _ask(BuildContext context, String name, String error) async {
    final retry = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Upload failed'),
        content: Text(failureText(name, error)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
    return retry == true;
  }

  static void listen(
    Map<String, dynamic> data,
    bool Function() mounted,
    BuildContext context,
  ) {
    data['onUploadProgress'] = (String message, double progress) {};
    data['onUploadRetry'] = (String name, String error) async {
      if (!mounted() || !context.mounted) return false;
      return _ask(context, name, error);
    };
  }

  static Future<void> uploadNow(
    List<PickedFile> files,
    Future<Map<String, dynamic>> Function(PickedFile file) upload,
    bool Function() mounted,
    void Function(VoidCallback fn) setState,
    BuildContext context,
  ) async {
    final batch = <PickedFile>[];
    for (final file in files) {
      if (file.uploadCancelled || file.uploaded != null) continue;
      file.uploading = true;
      batch.add(file);
    }
    if (batch.isNotEmpty && mounted()) setState(() {});

    for (final file in batch) {
      if (file.uploaded != null || file.uploadCancelled) continue;
      try {
        file.uploaded = await upload(file);
        file.uploading = false;
        if (mounted()) setState(() {});
      } catch (e) {
        final raw = _errorText(e);
        file.uploading = false;
        file.uploaded = null;
        if (mounted()) setState(() {});
        if (_stillProcessing(raw) || !raw.startsWith('FAILED:')) {
          continue;
        }
        var message = raw.replaceFirst('FAILED:', '').trim();
        while (file.uploaded == null && !file.uploadCancelled) {
          if (!mounted() || !context.mounted) return;
          final retry = await _ask(context, file.name, message);
          if (!retry) {
            file.uploadCancelled = true;
            file.uploading = false;
            file.uploaded = null;
            if (mounted()) setState(() {});
            break;
          }
          file.uploading = true;
          if (mounted()) setState(() {});
          try {
            file.uploaded = await upload(file);
            file.uploading = false;
            if (mounted()) setState(() {});
          } catch (err) {
            final raw = _errorText(err);
            file.uploading = false;
            file.uploaded = null;
            if (mounted()) setState(() {});
            if (_stillProcessing(raw) || !raw.startsWith('FAILED:')) {
              break;
            }
            message = raw.replaceFirst('FAILED:', '').trim();
          }
        }
      }
    }
  }

  static Widget tileLoader(bool uploading) {
    if (!uploading) return const SizedBox.shrink();
    return Positioned.fill(
      child: Container(
        color: const Color(0x66000000),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  static Widget overlay({required bool visible}) {
    if (!visible) return const SizedBox.shrink();
    return const Stack(
      children: [
        ModalBarrier(dismissible: false, color: Color(0x33000000)),
        Center(
          child: CircularProgressIndicator(),
        ),
      ],
    );
  }
}
