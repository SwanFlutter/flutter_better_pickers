import 'dart:io';

import 'package:flutter_better_pickers/src/tools/media_manager_wrapper.dart';
import 'package:material_ui/material_ui.dart';

/// نمایش بندانگشتی سبک برای یک تصویر یا ویدیو.
///
/// بارگذاری از طریق [MediaManagerWrapper.getThumbnailPath] انجام می‌شود که
/// کش LRU، محدودیت هم‌زمانی و ادغام درخواست‌های تکراری دارد. اگر مسیر
/// بندانگشتی از قبل در کش باشد، همان اول به‌صورت همگام خوانده می‌شود تا
/// هنگام اسکرول، پلیس‌هولدر/پرش نداشته باشیم. فایل کوچک حاصل با
/// `Image.file(cacheWidth: ...)` رسم می‌شود تا پیکسل‌های رمزگشایی‌شده کم
/// بمانند و توسط ImageCache محدود خود Flutter مدیریت شوند.
class GalleryThumb extends StatefulWidget {
  final String path;
  final String kind; // 'image' | 'video'
  final BoxFit fit;
  final bool showVideoBadge;

  /// عرض رمزگشایی تصویر به پیکسل فیزیکی. برای تایل‌های سه‌ستونهٔ گوشی
  /// (حدود ۲۴۰ پیکسل) مقدار ۲۵۶ کافی است و حافظه و زمان رمزگشایی را کم نگه می‌دارد.
  final int cacheWidth;

  const GalleryThumb({
    super.key,
    required this.path,
    this.kind = 'image',
    this.fit = BoxFit.cover,
    this.showVideoBadge = false,
    this.cacheWidth = 256,
  });

  @override
  State<GalleryThumb> createState() => _GalleryThumbState();
}

class _GalleryThumbState extends State<GalleryThumb> {
  String? _thumbPath;
  bool _resolved = false;

  @override
  void initState() {
    super.initState();
    _initFromCacheOrResolve();
  }

  @override
  void didUpdateWidget(GalleryThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path || oldWidget.kind != widget.kind) {
      _thumbPath = null;
      _resolved = false;
      // اگر مسیر جدید در کش است، بدون پلیس‌هولدر همان لحظه نمایش داده می‌شود.
      _initFromCacheOrResolve();
    }
  }

  /// اول کش را همگام نگاه می‌کند؛ فقط در صورت نبودن، درخواست async می‌فرستد.
  void _initFromCacheOrResolve() {
    final cached = MediaManagerWrapper.peekThumbnailPath(widget.path);
    if (cached != null) {
      _thumbPath = cached;
      _resolved = true;
    } else {
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final requestedPath = widget.path;
    final requestedKind = widget.kind;
    final path = await MediaManagerWrapper.getThumbnailPath(
      requestedPath,
      kind: requestedKind,
    );
    // اگر در این فاصله ویجت برای مسیر دیگری بازاستفاده شده باشد، نتیجه را دور بریز.
    if (!mounted ||
        widget.path != requestedPath ||
        widget.kind != requestedKind) {
      return;
    }
    setState(() {
      _thumbPath = path;
      _resolved = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_resolved) {
      return const _ThumbPlaceholder();
    }

    // ابتدا بندانگشتی ساخته‌شده؛ برای تصاویر در صورت نبودن آن، خود فایل اصلی.
    final File file;
    if (_thumbPath != null) {
      file = File(_thumbPath!);
    } else if (widget.kind == 'image') {
      file = File(widget.path);
    } else {
      return _ThumbPlaceholder(
        showError: true,
        isVideo: widget.kind == 'video',
      );
    }

    return Image.file(
      file,
      fit: widget.fit,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: widget.cacheWidth,
      filterQuality: FilterQuality.low,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) =>
          _ThumbPlaceholder(showError: true, isVideo: widget.kind == 'video'),
    );
  }
}

/// پلیس‌هولدر تیره و ارزان (بدون گرادیان/افکت) تا در حین اسکرول هزینه‌ای نداشته باشد.
class _ThumbPlaceholder extends StatelessWidget {
  final bool showError;
  final bool isVideo;

  const _ThumbPlaceholder({this.showError = false, this.isVideo = false});

  @override
  Widget build(BuildContext context) {
    if (!showError) {
      return const ColoredBox(color: Color(0xFF232E3C));
    }
    return ColoredBox(
      color: const Color(0xFF232E3C),
      child: Center(
        child: Icon(
          isVideo ? Icons.videocam_off_outlined : Icons.broken_image_outlined,
          color: const Color(0xFF8B9BA5),
          size: 22,
        ),
      ),
    );
  }
}
