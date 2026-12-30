import 'package:flutter_better_pickers/src/tools/media_manager_wrapper.dart';
import 'package:media_manager/media_manager.dart';

enum MyRequestType { common, audio, image, video, all }

/// Media access management with Android and iOS support.
///
/// Path retrieval is handled via the cross-platform `media_manager`;
/// therefore, this class does not depend on platform-specific packages.
class MediaServices {
  static final MediaManager _mediaManager = MediaManager();

  /// Requests permissions and retrieves paths for the device's public directories.
  ///
  /// Paths are obtained in a cross-platform manner from `path_provider_master`.
  static Future<List<String>> loadAlbums(MyRequestType requestType) async {
    try {
      final hasPermission = await MediaManagerWrapper.requestPermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied');
      }
      final paths = await MediaManagerWrapper.getDirectoryPaths();
      return paths.values.toList();
    } catch (e) {
      throw Exception('Error loading albums: $e');
    }
  }

  /// دریافت فایل‌های یک دایرکتوری
  static Future<List<String>> loadAssets(String directoryPath) async {
    try {
      final contents = await _mediaManager.getDirectoryContents(
        path: directoryPath,
      );
      return contents
          .where((item) => item['isDirectory'] == false)
          .map((item) => item['path'] as String)
          .toList();
    } catch (e) {
      throw Exception('Error loading assets: $e');
    }
  }

  /// دریافت تمام تصاویر
  static Future<List<String>> getAllImages() async {
    try {
      return await MediaManagerWrapper.getAllImages();
    } catch (e) {
      throw Exception('Error loading images: $e');
    }
  }

  /// دریافت تمام ویدئوها
  static Future<List<String>> getAllVideos() async {
    try {
      return await MediaManagerWrapper.getAllVideos();
    } catch (e) {
      throw Exception('Error loading videos: $e');
    }
  }

  /// دریافت تمام فایل‌های صوتی
  static Future<List<String>> getAllAudio() async {
    try {
      return await MediaManagerWrapper.getAllAudio();
    } catch (e) {
      throw Exception('Error loading audio: $e');
    }
  }

  /// دریافت تمام اسناد
  static Future<List<String>> getAllDocuments() async {
    try {
      return await MediaManagerWrapper.getAllDocuments();
    } catch (e) {
      throw Exception('Error loading documents: $e');
    }
  }

  /// دریافت تمام فایل‌های فشرده
  static Future<List<String>> getAllZipFiles() async {
    try {
      return await MediaManagerWrapper.getAllZipFiles();
    } catch (e) {
      throw Exception('Error loading zip files: $e');
    }
  }
}
