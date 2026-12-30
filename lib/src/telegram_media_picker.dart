// ignore_for_file: use_build_context_synchronously

import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_better_pickers/flutter_better_pickers.dart';
import 'package:flutter_better_pickers/src/tools/media_manager_wrapper.dart';
import 'package:flutter_better_pickers/src/tools/theme_generator.dart';
import 'package:flutter_better_pickers/src/widget/telegram/audio_telegram_widget.dart';
import 'package:flutter_better_pickers/src/widget/telegram/defult_builder_widget.dart';
import 'package:flutter_better_pickers/src/widget/telegram/file_device_widget.dart';
import 'package:flutter_better_pickers/src/widget/telegram/video_telegram_widget.dart';
import 'package:material_ui/material_ui.dart';

typedef OnMediaPicked = void Function(
  List<String>? assets,
  List<String>? files,
);

/// Active tab of the Telegram-style sheet. Driving it through a [ValueNotifier]
/// lets us rebuild only the sheet body instead of the whole overlay/backdrop.
enum _SheetTab { gallery, video, audio, file }

class TelegramMediaPickers extends StatefulWidget {
  final int maxCountPickMedia;
  final MyRequestType requestType;
  // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
  // final bool isRealCameraView;
  final OnMediaPicked? onMediaPicked;
  final int maxCountPickFiles;
  // final CameraImageSettings? cameraImageSettings;

  /// Labels for internationalization
  final PickerLabels? labels;

  /// Style configuration
  final PickerStyle? style;

  const TelegramMediaPickers({
    super.key,
    required this.maxCountPickMedia,
    this.requestType = MyRequestType.all,
    // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
    // this.isRealCameraView = true,
    this.onMediaPicked,
    this.maxCountPickFiles = 5,
    // this.cameraImageSettings,
    this.labels,
    this.style,
  });

  @override
  State<TelegramMediaPickers> createState() => TelegramMediaPickersState();
}

class TelegramMediaPickersState extends State<TelegramMediaPickers>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late ThemeData _pickerTheme;

  PickerLabels get _labels => widget.labels ?? const PickerLabels();
  PickerStyle get _style => widget.style ?? const PickerStyle();

  bool isDraggableOpen = false;
  late DraggableScrollableController _controller;

  /// فقط دو حالت را نشان می‌دهد: 0.0 (شیت تمام‌صفحه نیست) و 1.0 (تمام‌صفحه).
  /// مقدار فقط وقتی شیت از آستانهٔ ۰٫۹ عبور کند عوض می‌شود تا در حین درگ،
  /// هدر/نوار تب/گرید هر فریم بازسازی نشوند.
  final ValueNotifier<double> _sizeNotifier = ValueNotifier<double>(0.0);

  /// Active tab. Swapping it rebuilds only the sheet body.
  final ValueNotifier<_SheetTab> _tabNotifier = ValueNotifier<_SheetTab>(
    _SheetTab.gallery,
  );

  /// Currently displayed album path. Header/app-bar title listen to this.
  final ValueNotifier<String?> _selectedAlbumNotifier = ValueNotifier<String?>(
    null,
  );

  /// Images of the currently selected album. The gallery grid listens to this
  /// so switching albums never rebuilds the backdrop or reloads the device.
  final ValueNotifier<List<String>> _assetsNotifier =
      ValueNotifier<List<String>>(const []);

  OverlayEntry? _overlayEntry;

  List<String> albumPaths = [];
  List<int> albumFileCounts = [];
  List<File?> albumFirstImageFiles = [];

  /// All image paths grouped by their parent directory, built once per load so
  /// switching albums never re-scans the device.
  final Map<String, List<String>> _albumGroups = {};

  final ValueNotifier<bool> _loadingNotifier = ValueNotifier<bool>(true);

  /// اسکرول‌کنترلر فعلی شیت (از builder خود DraggableScrollableSheet).
  ScrollController? _sheetScrollController;

  /// عبور از آستانهٔ ۰٫۹ (نیمه ↔ تمام‌صفحه) — نه هر فریم درگ.
  void _onControllerChanged() {
    if (!_controller.isAttached) return;
    final value = _controller.size > 0.9 ? 1.0 : 0.0;
    if (_sizeNotifier.value != value) {
      _sizeNotifier.value = value;
    }
  }

  /// با عوض شدن تب، اگر شیت تمام‌صفحه است لیست تب جدید از بالا شروع شود.
  void _onTabChanged() {
    final controller = _sheetScrollController;
    if (controller == null || !controller.hasClients) return;
    if (_sizeNotifier.value > 0.9 && controller.offset > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !controller.hasClients) return;
        controller.jumpTo(controller.position.minScrollExtent);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = DraggableScrollableController();
    _controller.addListener(_onControllerChanged);
    _tabNotifier.addListener(_onTabChanged);
    _pickerTheme = ThemeGenerator.generateTheme(style: _style);
    loadAlbums();
  }

  @override
  void didUpdateWidget(covariant TelegramMediaPickers oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style) {
      _pickerTheme = ThemeGenerator.generateTheme(style: _style);
      _overlayEntry?.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _tabNotifier.removeListener(_onTabChanged);
    _overlayEntry?.remove();
    _sizeNotifier.dispose();
    _tabNotifier.dispose();
    _selectedAlbumNotifier.dispose();
    _assetsNotifier.dispose();
    _loadingNotifier.dispose();
    super.dispose();
  }

  void toggleSheet(BuildContext context) {
    debugPrint('DBG toggleSheet: open=$isDraggableOpen mounted=$mounted');
    if (isDraggableOpen) {
      _overlayEntry?.remove();
      _overlayEntry = null;
      _tabNotifier.value = _SheetTab.gallery;
    } else {
      _tabNotifier.value = _SheetTab.gallery;
      _overlayEntry = _createOverlayEntry();
      Overlay.of(context).insert(_overlayEntry!);
    }
    setState(() {
      isDraggableOpen = !isDraggableOpen;
    });
  }

  Future<void> loadAlbums({BuildContext? context}) async {
    _loadingNotifier.value = true;
    try {
      List<String> paths = [];
      switch (widget.requestType) {
        case MyRequestType.image:
          paths = await MediaManagerWrapper.getAllImages();
          break;
        case MyRequestType.video:
          paths = await MediaManagerWrapper.getAllVideos();
          break;
        case MyRequestType.audio:
          paths = await MediaManagerWrapper.getAllAudio();
          break;
        case MyRequestType.common:
        case MyRequestType.all:
          paths = await MediaManagerWrapper.getAllImages();
      }

      // Group by directory once; album switches read from this map.
      _albumGroups.clear();
      for (final path in paths) {
        final dir = File(path).parent.path;
        _albumGroups.putIfAbsent(dir, () => <String>[]).add(path);
      }

      final keys = _albumGroups.keys.toList();
      final fileCounts = <int>[];
      final firstImageFiles = <File?>[];
      for (final key in keys) {
        final group = _albumGroups[key]!;
        fileCounts.add(group.length);
        firstImageFiles.add(group.isNotEmpty ? File(group.first) : null);
      }

      if (!mounted) return;
      albumPaths = keys;
      albumFileCounts = fileCounts;
      albumFirstImageFiles = firstImageFiles;
      if (albumPaths.isNotEmpty) {
        _selectedAlbumNotifier.value = albumPaths.first;
        _assetsNotifier.value = _albumGroups[albumPaths.first] ?? const [];
      } else {
        _selectedAlbumNotifier.value = null;
        _assetsNotifier.value = const [];
      }
      _loadingNotifier.value = false;
    } catch (e) {
      debugPrint('Error loading albums: $e');
      if (!mounted) return;
      _loadingNotifier.value = false;
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading albums: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Switch album by reading the pre-grouped map — no device re-scan and no
  /// full overlay rebuild (only the grid and title listeners react).
  void _selectAlbum(String albumPath) {
    _selectedAlbumNotifier.value = albumPath;
    _assetsNotifier.value = _albumGroups[albumPath] ?? const [];
  }

  OverlayEntry _createOverlayEntry() {
    return OverlayEntry(
      builder: (context) {
        debugPrint('DBG overlay builder called');
        return Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: MediaQuery.of(context).size.height,
          child: Material(
            color: Colors.transparent,
            child: Theme(
              data: _pickerTheme,
              child: Stack(
                children: [
                  // پس‌زمینهٔ نیمه‌تاریک برای بستن شیت با لمس بیرون آن (خواهر شیت،
                  // نه والدش، تا لمس داخل شیت به آن نرسد).
                  // قبلاً این‌جا BackdropFilter با بلور بود که روی اندروید ۹ در حین
                  // جابه‌جایی شیت فشار زیادی به GPU می‌آورد؛ حالا فقط یک لایهٔ رنگ است.
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => toggleSheet(context),
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Stack(
                      children: [
                        DraggableScrollableSheet(
                          controller: _controller,
                          initialChildSize: 0.6,
                          minChildSize: 0.2,
                          maxChildSize: 1.0,
                          expand: true,
                          snap: true,
                          snapSizes: const [0.6, 1.0],
                          builder: (context, scrollController) {
                            _sheetScrollController = scrollController;
                            // _SheetSurface فقط در عبور از آستانهٔ ۰٫۹ (گرد/صاف شدن
                            // گوشه‌های بالا) بازسازی می‌شود؛ محتوای تب به‌عنوان
                            // child کش می‌شود و بازسازی نمی‌شود.
                            return _SheetSurface(
                              sizeListenable: _sizeNotifier,
                              backgroundColor: _style.backgroundColor,
                              child: ValueListenableBuilder<_SheetTab>(
                                valueListenable: _tabNotifier,
                                builder: (context, tab, _) {
                                  return _buildTabBody(tab, scrollController);
                                },
                              ),
                            );
                          },
                        ),
                        _buildFloatingHeader(context),
                        _buildBottomBar(context),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabBody(_SheetTab tab, ScrollController scrollController) {
    switch (tab) {
      case _SheetTab.file:
        return FileListScreen(
          scrollController: scrollController,
          overlayEntry: _overlayEntry!,
          maxCountPickFiles: widget.maxCountPickFiles,
          labels: _labels,
          style: _style,
          toggleSheet: () => toggleSheet(context),
          onFilesSelected: (assets, selectedFiles) {
            widget.onMediaPicked?.call(null, selectedFiles);
          },
        );
      case _SheetTab.video:
        return VideoOnlyPage(
          widget: widget,
          controller: scrollController,
          maxCountPickFiles: widget.maxCountPickFiles,
          overlayEntry: _overlayEntry!,
          assetsList: const [],
          selectedAlbum: _selectedAlbumNotifier.value ?? '',
          selectedEntity: null,
          toggleSheet: () => toggleSheet(context),
          onFilesSelected: (assets, selectedFiles) {
            widget.onMediaPicked?.call(null, selectedFiles);
          },
        );
      case _SheetTab.audio:
        return AudioTelegramWidget(
          scrollController: scrollController,
          maxCountPickFiles: widget.maxCountPickFiles,
          overlayEntry: _overlayEntry!,
          labels: _labels,
          style: _style,
          toggleSheet: () => toggleSheet(context),
          onFilesSelected: (assets, selectedFiles) {
            widget.onMediaPicked?.call(null, selectedFiles);
          },
        );
      case _SheetTab.gallery:
        return DefultBuilderWidget(
          widget: widget,
          sizeListenable: _sizeNotifier,
          assetsListenable: _assetsNotifier,
          selectedAlbumListenable: _selectedAlbumNotifier,
          loadingListenable: _loadingNotifier,
          toggleSheet: () => toggleSheet(context),
          loadAlbums: loadAlbums,
          overlayEntry: _overlayEntry!,
          // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
          // isRealCameraView: widget.isRealCameraView,
          controller: scrollController,
          onMediaPicked: (assets, files) {
            widget.onMediaPicked?.call(assets, null);
          },
        );
    }
  }

  /// هدر شناور روی گرید در حالت تمام‌صفحه (استایل تلگرام):
  /// دکمهٔ دایره‌ای تیرهٔ بازگشت در چپ + قرص نیمه‌شفاف نام آلبوم در وسط.
  /// تا وقتی شیت به حالت تمام‌صفحه نرسیده، پنهان (و غیرقابل لمس) است.
  Widget _buildFloatingHeader(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _sizeNotifier,
      builder: (context, size, child) {
        final showHeader = size > 0.9;
        return Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !showHeader,
            child: AnimatedOpacity(
              opacity: showHeader ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: child,
            ),
          ),
        );
      },
      // child یک‌بار ساخته می‌شود و با تغییر وضعیت هدر بازسازی نمی‌شود.
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
        child: SizedBox(
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // دکمهٔ دایره‌ای بازگشت / بستن شیت
              Align(
                alignment: Alignment.centerLeft,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.42),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => toggleSheet(context),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        CupertinoIcons.chevron_back,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
              // قرص وسط: نام آلبوم فعلی + فلش پایین؛ لمس = انتخاب آلبوم
              ValueListenableBuilder<String?>(
                valueListenable: _selectedAlbumNotifier,
                builder: (context, albumPath, _) {
                  final title = (albumPath != null && albumPath.isNotEmpty)
                      ? albumPath.split('/').last
                      : _labels.gallery;
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width - 150,
                    ),
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(20),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _showAlbumDialog(context),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 9, 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.42),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: PopupMenuButton<String>(
                    tooltip: _labels.cancelButtonText,
                    padding: EdgeInsets.zero,
                    onSelected: (_) => toggleSheet(context),
                    icon: const Icon(Icons.more_vert, color: Colors.white),
                    itemBuilder: (context) => [
                      PopupMenuItem<String>(
                        value: 'close',
                        child: Text(_labels.cancelButtonText),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// نوار تب شناور پایین شیت (استایل تلگرام): گوشه‌های بالایی گرد، آیکون بالا و
  /// برچسب زیر آن، تب فعال آبی و بقیه خاکستری. ترتیب: گالری، ویدیو، صوت، فایل.
  /// فقط وقتی شیت تمام‌صفحه نیست نمایش داده می‌شود.
  Widget _buildBottomBar(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _sizeNotifier,
      builder: (context, size, child) {
        final showBottomBar = size <= 0.9;
        return Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !showBottomBar,
            child: AnimatedOpacity(
              opacity: showBottomBar ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: child,
            ),
          ),
        );
      },
      // نوار تب فقط یک‌بار ساخته می‌شود؛ باز/بسته شدنش (شفافیت) بازسازی‌اش نمی‌کند.
      child: _buildTabBar(),
    );
  }

  Widget _buildTabBar() {
    final activeColor = _style.tabIndicatorColor;
    const inactiveColor = Colors.white;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xF21C1C29),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: ValueListenableBuilder<_SheetTab>(
            valueListenable: _tabNotifier,
            builder: (context, tab, _) {
              return SizedBox(
                height: 64,
                child: Row(
                  children: [
                    _buildBottomBarItem(
                      icon: CupertinoIcons.photo,
                      label: _labels.gallery,
                      isActive: tab == _SheetTab.gallery,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      onTap: () => _selectTab(_SheetTab.gallery),
                    ),
                    _buildBottomBarItem(
                      icon: CupertinoIcons.video_camera,
                      label: _labels.videosTab,
                      isActive: tab == _SheetTab.video,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      onTap: () => _selectTab(_SheetTab.video),
                    ),
                    _buildBottomBarItem(
                      icon: CupertinoIcons.music_note,
                      label: _labels.audioTab,
                      isActive: tab == _SheetTab.audio,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      onTap: () => _selectTab(_SheetTab.audio),
                    ),
                    _buildBottomBarItem(
                      icon: CupertinoIcons.doc,
                      label: _labels.filesTab,
                      isActive: tab == _SheetTab.file,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      onTap: () => _selectTab(_SheetTab.file),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// تغییر تب: با لمس تب فعالِ غیرگالری به گالری برمی‌گردیم.
  void _selectTab(_SheetTab tab) {
    if (_tabNotifier.value == tab && tab != _SheetTab.gallery) {
      _tabNotifier.value = _SheetTab.gallery;
    } else {
      _tabNotifier.value = tab;
    }
  }

  Widget _buildBottomBarItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required Color activeColor,
    required Color inactiveColor,
    required VoidCallback onTap,
  }) {
    final color = isActive ? activeColor : inactiveColor;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          padding: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color: isActive ? activeColor.withValues(alpha: 0.12) : null,
            borderRadius: BorderRadius.circular(26),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAlbumDialog(BuildContext context) {
    OverlayEntry? albumOverlay;

    albumOverlay = OverlayEntry(
      builder: (ctx) => GestureDetector(
        onTap: () => albumOverlay?.remove(),
        child: Material(
          color: Colors.black54,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: GestureDetector(
                onTap: () {}, // Prevent closing when tapping inside
                child: Container(
                  decoration: BoxDecoration(
                    color: _style.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _labels.selectAlbum,
                              style: TextStyle(
                                color: _style.textColor,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: _style.textColor),
                              onPressed: () => albumOverlay?.remove(),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ValueListenableBuilder<String?>(
                          valueListenable: _selectedAlbumNotifier,
                          builder: (context, selectedAlbum, _) {
                            return ListView.builder(
                              itemCount: albumPaths.length,
                              itemBuilder: (context, index) {
                                final albumName = albumPaths[index]
                                    .split('/')
                                    .last;
                                final isSelected =
                                    albumPaths[index] == selectedAlbum;

                                return ListTile(
                                  leading: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: albumFirstImageFiles[index] != null
                                        ? Image.file(
                                            albumFirstImageFiles[index]!,
                                            width: 50,
                                            height: 50,
                                            cacheWidth: 100,
                                            filterQuality: FilterQuality.low,
                                            fit: BoxFit.cover,
                                          )
                                        : Container(
                                            width: 50,
                                            height: 50,
                                            color: Colors.grey,
                                            child: const Icon(Icons.folder),
                                          ),
                                  ),
                                  title: Text(
                                    albumName,
                                    style: TextStyle(
                                      color: _style.textColor,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${albumFileCounts[index]} ${_labels.imagesTab}',
                                    style: TextStyle(
                                      color: _style.textColor.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                  trailing: isSelected
                                      ? Icon(
                                          Icons.check_circle,
                                          color: _style.primaryColor,
                                        )
                                      : null,
                                  onTap: () {
                                    _selectAlbum(albumPaths[index]);
                                    albumOverlay?.remove();
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(albumOverlay);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return PopScope<Object?>(
      canPop: !isDraggableOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isDraggableOpen) toggleSheet(context);
      },
      child: const SizedBox.shrink(),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

/// سطح شیت: پس‌زمینهٔ رنگی با گوشه‌های گردِ بالا که در حالت تمام‌صفحه (size > 0.9)
/// به گوشهٔ صاف تبدیل می‌شود. فقط به [sizeListenable] گوش می‌دهد که آن هم تنها
/// در عبور از آستانه تغییر می‌کند؛ پس حین درگ هیچ بازسازی‌ای رخ نمی‌دهد.
class _SheetSurface extends StatelessWidget {
  final ValueListenable<double> sizeListenable;
  final Color backgroundColor;
  final Widget child;

  const _SheetSurface({
    required this.sizeListenable,
    required this.backgroundColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: sizeListenable,
      builder: (context, size, child) {
        final expanded = size > 0.9;
        return ClipRRect(
          borderRadius: expanded
              ? BorderRadius.zero
              : const BorderRadius.vertical(top: Radius.circular(18)),
          child: ColoredBox(color: backgroundColor, child: child),
        );
      },
      // محتوای تب به‌صورت child پاس داده می‌شود تا با تغییر آستانه بازسازی نشود.
      child: child,
    );
  }
}
