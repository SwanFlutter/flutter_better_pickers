import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_better_pickers/src/tools/media_cache_manager.dart';
import 'package:media_manager/media_manager.dart';
import 'package:path_provider_master/path_provider_master.dart';
import 'package:permission_handler/permission_handler.dart';

/// Wrapper for media_manager. Media scanning goes through `media_manager`
/// (multi-platform), so this wrapper avoids single-platform dependencies.
class MediaManagerWrapper {
  static final MediaManager _mediaManager = MediaManager();

  /// LRU-bounded byte cache + concurrency-limited loader (shared singletons).
  static final MediaCacheManager _byteCache = MediaCacheManager();
  static final MediaLoadingQueue _loadQueue = MediaLoadingQueue();

  /// LRU-bounded cache of generated thumbnail **file paths** (not bytes).
  ///
  /// Storing paths instead of decoded bytes keeps RAM flat: the actual pixels
  /// are decoded on demand by `Image.file` and evicted by Flutter's own bounded
  /// `ImageCache`. We only remember which small thumbnail file belongs to each
  /// source path so we never hit the platform channel twice for the same item.
  // سقف کش مسیر بندانگشتی‌ها؛ برای آلبوم‌های بزرگ (بیش از ۸۰۰ عکس) کمی بزرگ‌تر
  // گرفته شده تا هنگام اسکرول به بالا/پایین، مسیرها زودتر از کش خارج نشوند.
  static const int _maxThumbPaths = 2000;
  static final LinkedHashMap<String, String> _thumbPathCache = LinkedHashMap();

  /// Coalesce concurrent identical requests so a fast fling that builds the
  /// same tile several times only issues one native `getThumbnail` call.
  static final Map<String, Future<String?>> _thumbInFlight = {};

  /// Concurrency gate: a `GridView` can ask for dozens of thumbnails in a
  /// single frame. Firing them all at once floods the platform channel and
  /// jank-locks the UI thread, so we cap how many run in parallel and queue
  /// the rest.
  static const int _maxThumbConcurrent = 4;
  static int _thumbActive = 0;
  static final Queue<_ThumbRequest> _thumbQueue = Queue();

  /// Cached lists of collected media paths per type, so switching albums or
  /// re-opening the sheet does not re-scan the whole device.
  static final Map<MediaType, List<String>> _pathCache = {};

  static Future<bool>? _permissionRequestInFlight;

  static Future<bool> _requestPermissions({
    required bool photos,
    required bool videos,
    required bool audio,
    required bool storage,
  }) async {
    if (Platform.isAndroid) {
      final mediaPermissions = <Permission>[];
      if (photos) mediaPermissions.add(Permission.photos);
      if (videos) mediaPermissions.add(Permission.videos);
      if (audio) mediaPermissions.add(Permission.audio);

      if (mediaPermissions.isNotEmpty) {
        final statuses = await mediaPermissions.request();
        final mediaOk = statuses.values.every(
          (s) => s.isGranted || s.isLimited,
        );
        if (mediaOk) {
          return true;
        }
      }

      if (storage) {
        final storageStatus = await Permission.storage.request();
        return storageStatus.isGranted;
      }

      return false;
    }

    final permissions = <Permission>[];
    if (photos) permissions.add(Permission.photos);
    if (videos) permissions.add(Permission.videos);
    if (audio) permissions.add(Permission.audio);
    if (storage) permissions.add(Permission.storage);

    if (permissions.isEmpty) {
      return true;
    }

    final statuses = await permissions.request();
    return statuses.values.every((s) => s.isGranted || s.isLimited);
  }

  static Future<bool> _ensurePermission({
    required bool photos,
    required bool videos,
    required bool audio,
    required bool storage,
  }) async {
    final inFlight = _permissionRequestInFlight;
    if (inFlight != null) {
      return await inFlight;
    }

    final future = _requestPermissions(
      photos: photos,
      videos: videos,
      audio: audio,
      storage: storage,
    );
    _permissionRequestInFlight = future;
    try {
      return await future;
    } finally {
      if (_permissionRequestInFlight == future) {
        _permissionRequestInFlight = null;
      }
    }
  }

  /// درخواست مجوز
  static Future<bool> requestPermission() async {
    try {
      return await _ensurePermission(
        photos: true,
        videos: true,
        audio: true,
        storage: !Platform.isIOS,
      );
    } catch (e) {
      throw Exception('Permission request failed: $e');
    }
  }

  /// جمع‌آوری همه صفحات یک نوع رسانه به‌صورت لیست مسیرها (با کش)
  static Future<List<String>> _collectAllPaths(MediaType type) async {
    final cached = _pathCache[type];
    if (cached != null) {
      return cached;
    }

    const pageSize = 200;
    final result = <String>[];
    var page = 0;
    while (true) {
      final items = await _mediaManager.getMediaPage(
        type: type,
        page: page,
        pageSize: pageSize,
      );
      if (items.isEmpty) break;
      for (final item in items) {
        result.add(item.path ?? item.uri);
      }
      if (items.length < pageSize) break;
      page++;
    }
    _pathCache[type] = result;
    return result;
  }

  /// باطل کردن کش مسیرها (مثلاً بعد از گرفتن عکس با دوربین)
  static void invalidatePathCache([MediaType? type]) {
    if (type == null) {
      _pathCache.clear();
    } else {
      _pathCache.remove(type);
    }
  }

  /// دریافت تمام تصاویر
  static Future<List<String>> getAllImages() async {
    try {
      final hasPermission = await _ensurePermission(
        photos: true,
        videos: false,
        audio: false,
        storage: !Platform.isIOS,
      );
      if (!hasPermission) throw Exception('Permission denied');
      return await _collectAllPaths(MediaType.image);
    } catch (e) {
      throw Exception('Error loading images: $e');
    }
  }

  /// دریافت تمام ویدئوها
  static Future<List<String>> getAllVideos() async {
    try {
      final hasPermission = await _ensurePermission(
        photos: false,
        videos: true,
        audio: false,
        storage: !Platform.isIOS,
      );
      if (!hasPermission) throw Exception('Permission denied');
      return await _collectAllPaths(MediaType.video);
    } catch (e) {
      throw Exception('Error loading videos: $e');
    }
  }

  /// دریافت تمام فایل‌های صوتی
  static Future<List<String>> getAllAudio() async {
    try {
      final hasPermission = await _ensurePermission(
        photos: false,
        videos: false,
        audio: true,
        storage: !Platform.isIOS,
      );
      if (!hasPermission) throw Exception('Permission denied');
      return await _collectAllPaths(MediaType.audio);
    } catch (e) {
      throw Exception('Error loading audio: $e');
    }
  }

  /// دریافت تمام اسناد
  static Future<List<String>> getAllDocuments() async {
    try {
      final hasPermission = await requestPermission();
      if (!hasPermission) throw Exception('Permission denied');
      return await _collectAllPaths(MediaType.document);
    } catch (e) {
      throw Exception('Error loading documents: $e');
    }
  }

  /// دریافت تمام فایل‌های فشرده
  static Future<List<String>> getAllZipFiles() async {
    try {
      final hasPermission = await requestPermission();
      if (!hasPermission) throw Exception('Permission denied');
      const pageSize = 200;
      final result = <String>[];
      var page = 0;
      while (true) {
        final items = await _mediaManager.getArchiveFiles(
          page: page,
          pageSize: pageSize,
        );
        if (items.isEmpty) break;
        for (final item in items) {
          result.add(item.path ?? item.uri);
        }
        if (items.length < pageSize) break;
        page++;
      }
      return result;
    } catch (e) {
      throw Exception('Error loading zip files: $e');
    }
  }

  /// دریافت **مسیر** فایل thumbnail (نه بایت‌ها).
  ///
  /// این روش ترجیحیِ بارگذاری پیش‌نمایش است: خروجی را با
  /// `Image.file(File(path), cacheWidth: ...)` نمایش دهید تا مدیریت حافظهٔ
  /// تصویر بر عهدهٔ ImageCache محدودِ خود Flutter باشد و RAM ثابت بماند.
  ///
  /// درخواست‌های تکراری ادغام می‌شوند و همزمانی محدود است تا اسکرول روان بماند.
  /// خواندن همگام مسیر بندانگشتی از کش (بدون تغییر ترتیب LRU).
  ///
  /// [GalleryThumb] در اولین فریمِ ساختِ تایل این را صدا می‌زند تا اگر
  /// بندانگشتی قبلاً ساخته شده باشد، بدون یک فریم پلیس‌هولدر مستقیماً تصویر
  /// نمایش داده شود (کاهش پرش/فلش هنگام اسکرول).
  static String? peekThumbnailPath(String path) => _thumbPathCache[path];

  static Future<String?> getThumbnailPath(
    String path, {
    String kind = 'image',
  }) {
    // LRU hit: touch (move to most-recently-used) and return immediately.
    final cached = _thumbPathCache.remove(path);
    if (cached != null) {
      _thumbPathCache[path] = cached;
      return Future.value(cached);
    }

    // Coalesce with an in-flight request for the same path.
    final inFlight = _thumbInFlight[path];
    if (inFlight != null) return inFlight;

    final completer = Completer<String?>();
    _thumbInFlight[path] = completer.future;
    _thumbQueue.add(_ThumbRequest(path, kind, completer));
    _drainThumbQueue();
    return completer.future;
  }

  static void _drainThumbQueue() {
    while (_thumbActive < _maxThumbConcurrent && _thumbQueue.isNotEmpty) {
      // LIFO: آخرین (تازه‌ترین) درخواست اول اجرا می‌شود. هنگام اسکرول سریع،
      // تایل‌هایی که کاربر همین حالا می‌بیند زودتر از تایل‌های قدیمی‌ترِ خارج از
      // دید، بندانگشتی می‌گیرند و حس روان‌بودن اسکرول بهتر می‌شود.
      final request = _thumbQueue.removeLast();
      _thumbActive++;
      _runThumbRequest(request);
    }
  }

  static Future<void> _runThumbRequest(_ThumbRequest request) async {
    String? result;
    try {
      result = await _mediaManager.getThumbnail(
        uriOrPath: request.path,
        width: 256,
        kind: request.kind,
      );
      if (result != null) {
        _thumbPathCache[request.path] = result;
        // Evict oldest entries once we exceed the cap.
        while (_thumbPathCache.length > _maxThumbPaths) {
          _thumbPathCache.remove(_thumbPathCache.keys.first);
        }
      }
    } catch (e) {
      debugPrint(
        'Error getting ${request.kind} thumbnail for ${request.path}: $e',
      );
    } finally {
      _thumbActive--;
      _thumbInFlight.remove(request.path);
      request.completer.complete(result);
      _drainThumbQueue();
    }
  }

  /// دریافت بایت‌های thumbnail (سازگاری با نسخه‌های قبلی).
  ///
  /// ترجیحاً از [getThumbnailPath] استفاده کنید؛ نگه‌داشتن بایت‌ها در RAM
  /// پرهزینه‌تر است.
  static Future<Uint8List?> _thumbnailBytes(String path, String kind) {
    return _loadQueue.loadImage(path, () async {
      try {
        final thumbPath = await getThumbnailPath(path, kind: kind);
        if (thumbPath == null) {
          return null;
        }
        return await File(thumbPath).readAsBytes();
      } catch (e) {
        debugPrint('Error getting $kind thumbnail bytes for $path: $e');
        return null;
      }
    });
  }

  /// دریافت مسیر پیش‌نمایش تصویر با کش
  static Future<String?> getImageThumbnailPath(String path) =>
      getThumbnailPath(path, kind: 'image');

  /// دریافت مسیر بندانگشتی ویدئو با کش
  static Future<String?> getVideoThumbnailPath(String path) =>
      getThumbnailPath(path, kind: 'video');

  /// دریافت پیش‌نمایش تصویر با کش (بایت — سازگاری قدیمی)
  static Future<Uint8List?> getImagePreview(String path) =>
      _thumbnailBytes(path, 'image');

  /// دریافت تصویر بندانگشتی ویدئو با کش (بایت — سازگاری قدیمی)
  static Future<Uint8List?> getVideoThumbnail(String path) =>
      _thumbnailBytes(path, 'video');

  /// Retrieves paths to the device's public directories.
  ///
  /// Uses `path_provider_master`, which is cross-platform (Android, iOS,
  /// Windows, macOS, Linux); therefore, unlike the previous version, it does not
  /// depend on platform-specific packages. Keys: `downloads`, `pictures`, `movies`,
  /// `music`, `documents`, and (Android only) `dcim`.
  static Future<Map<String, String>> getDirectoryPaths() async {
    final paths = <String, String>{};
    try {
      final downloads = await PathProviderMaster.getPublicDownloadsDirectory();
      final pictures = await PathProviderMaster.getPublicPicturesDirectory();
      final movies = await PathProviderMaster.getPublicVideosDirectory();
      final music = await PathProviderMaster.getPublicMusicDirectory();
      final documents = await PathProviderMaster.getPublicDocumentsDirectory();
      final dcim = await PathProviderMaster.getPublicDCIMDirectory();

      if (downloads != null) paths['downloads'] = downloads.path;
      if (pictures != null) paths['pictures'] = pictures.path;
      if (movies != null) paths['movies'] = movies.path;
      if (music != null) paths['music'] = music.path;
      if (documents != null) paths['documents'] = documents.path;
      if (dcim != null) paths['dcim'] = dcim.path;
    } catch (e) {
      throw Exception('Error getting directory paths: $e');
    }
    return paths;
  }

  /// دریافت محتویات دایرکتوری
  static Future<List<String>> getDirectoryContents(String path) async {
    try {
      final contents = await _mediaManager.getDirectoryContents(path: path);
      return contents
          .where((item) => item['isDirectory'] == false)
          .map((item) => item['path'] as String)
          .toList();
    } catch (e) {
      throw Exception('Error getting directory contents: $e');
    }
  }

  /// پاک کردن کش تصاویر (بایت‌های LRU + کش مسیرها + کش thumbnailها + کش نیتیو)
  static Future<void> clearImageCache() async {
    try {
      _byteCache.clearCache();
      _thumbPathCache.clear();
      _pathCache.clear();
      await _mediaManager.clearThumbnailCache();
    } catch (e) {
      throw Exception('Error clearing cache: $e');
    }
  }
}

/// یک درخواست تولید thumbnail در صف با محدودیت همزمانی.
class _ThumbRequest {
  final String path;
  final String kind;
  final Completer<String?> completer;

  _ThumbRequest(this.path, this.kind, this.completer);
}
