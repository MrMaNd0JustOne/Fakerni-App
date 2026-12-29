import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class MediaService {
  static final MediaService instance = MediaService._();
  MediaService._();

  final ImagePicker _picker = ImagePicker();
  static const _uuid = Uuid();
  static const MethodChannel _shareChannel = MethodChannel('com.kabbani.fakerni/share');

  Future<Directory> _attachmentsDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'fakerni_screenshots'));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  Future<String?> copyToPermanentStorage(String sourcePath) async {
    try {
      final src = File(sourcePath);
      if (!src.existsSync()) return null;
      final dir = await _attachmentsDir();
      final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
      final target = p.join(dir.path, 'img_${_uuid.v4()}$ext');
      await src.copy(target);
      return target;
    } catch (_) {
      return null;
    }
  }

  Future<String?> pickImage({bool fromCamera = false}) async {
    try {
      final picked = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (picked == null) return null;
      return await copyToPermanentStorage(picked.path);
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> pickMultipleImages() async {
    try {
      final list = await _picker.pickMultiImage(imageQuality: 85, maxWidth: 1920);
      final results = <String>[];
      for (final x in list) {
        final saved = await copyToPermanentStorage(x.path);
        if (saved != null) results.add(saved);
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  Future<void> deleteLocalFile(String path) async {
    try {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    } catch (_) {}
  }

  Future<Map<String, String>?> getInitialShare() async {
    try {
      final res = await _shareChannel.invokeMethod<Map<dynamic, dynamic>>('getInitialShare');
      if (res == null) return null;
      return res.map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return null;
    }
  }

  void listenForIncomingShares(void Function(Map<String, String> payload) onShare) {
    _shareChannel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedItem' && call.arguments is Map) {
        final raw = call.arguments as Map;
        onShare(raw.map((k, v) => MapEntry(k.toString(), v.toString())));
      }
    });
  }
}
