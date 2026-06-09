import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/app_colors.dart';

/// Shows a Camera / Gallery chooser and returns the picked photos as Files.
/// Camera returns a single shot; Gallery allows multi-select. Returns an empty
/// list if the user cancels.
Future<List<File>> pickPhotos(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColors.bg2,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Add Photos',
                  style: TextStyle(
                      color: AppColors.t1,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined,
                color: AppColors.orange),
            title: const Text('Take photo',
                style: TextStyle(color: AppColors.t1)),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined,
                color: AppColors.orange),
            title: const Text('Choose from gallery',
                style: TextStyle(color: AppColors.t1)),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (source == null) return [];

  final picker = ImagePicker();
  try {
    if (source == ImageSource.camera) {
      final shot =
          await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
      return shot == null ? [] : [File(shot.path)];
    }
    final picked = await picker.pickMultiImage(imageQuality: 70);
    return picked.map((x) => File(x.path)).toList();
  } catch (_) {
    return [];
  }
}
