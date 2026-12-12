import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';

class PickedAttachment {
  final File file;
  final String originalName;

  const PickedAttachment({
    required this.file,
    required this.originalName,
  });
}

enum _AttachmentSource { camera, file }

/// Prompts for Camera vs File on mobile (Android/iOS), or opens FilePicker directly on desktop.
/// Sets [isPickingFileProvider] while the native picker is active so the lock screen does not trigger.
Future<PickedAttachment?> pickAttachmentFile(
  BuildContext context,
  WidgetRef ref, {
  List<String>? allowedExtensions,
}) async {
  _AttachmentSource? source = _AttachmentSource.file;

  if (Platform.isAndroid || Platform.isIOS) {
    source = await showModalBottomSheet<_AttachmentSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Attach File',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.headingText,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                minTileHeight: 52,
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.skyBlue),
                title: const Text('Take Photo (Camera)'),
                onTap: () => Navigator.pop(sheetContext, _AttachmentSource.camera),
              ),
              ListTile(
                minTileHeight: 52,
                leading: const Icon(Icons.folder_open_outlined, color: AppColors.limeGreen),
                title: const Text('Choose File / Gallery'),
                onTap: () => Navigator.pop(sheetContext, _AttachmentSource.file),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return null;
  }

  ref.read(isPickingFileProvider.notifier).state = true;
  try {
    if (source == _AttachmentSource.camera) {
      final XFile? photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) return null;
      return PickedAttachment(
        file: File(photo.path),
        originalName: photo.name.isNotEmpty ? photo.name : 'camera_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
    }

    final result = await FilePicker.platform.pickFiles(
      type: allowedExtensions != null ? FileType.custom : FileType.any,
      allowedExtensions: allowedExtensions,
    );
    if (result != null && result.files.single.path != null) {
      return PickedAttachment(
        file: File(result.files.single.path!),
        originalName: result.files.single.name,
      );
    }
    return null;
  } finally {
    ref.read(isPickingFileProvider.notifier).state = false;
  }
}
