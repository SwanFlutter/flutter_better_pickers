// ignore_for_file: unnecessary_import

/// A comprehensive Flutter package for picking media (images and videos) from device storage.
///
/// flutter_better_pickers provides multiple picker modes with customizable UI and themes.
/// It supports Android and iOS platforms with features like:
/// - Multiple media selection
/// - Album/folder browsing
/// - Camera integration
/// - Customizable styling and labels
/// - Permission handling
library;

import 'dart:async';
import 'dart:io';

// TODO(camera): temporarily disabled because camera / image_picker_master
// conflict with flutter_saver. Uncomment when the conflict is resolved.
// import 'package:flutter/services.dart';
import 'package:flutter_better_pickers/src/bottom_sheet.dart';
import 'package:flutter_better_pickers/src/bottom_sheet_image_selector.dart';
import 'package:flutter_better_pickers/src/config/picker_labels.dart';
import 'package:flutter_better_pickers/src/config/picker_style.dart';
import 'package:flutter_better_pickers/src/custom_picker.dart';
import 'package:flutter_better_pickers/src/scaffold_bottom_sheet.dart';
import 'package:flutter_better_pickers/src/tools/media_services.dart'
    as media_services;
// TODO(camera): temporarily disabled because camera / image_picker_master
// conflict with flutter_saver. Uncomment when the conflict is resolved.
// import 'package:flutter_better_pickers/src/widget/global/camera_image_setting.dart';
// import 'package:flutter_saver/flutter_saver.dart';
// import 'package:image_picker_master/image_picker_master.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_manager/media_manager.dart';

export 'package:flutter_better_pickers/src/config/media_manager_config.dart';
export 'package:flutter_better_pickers/src/config/picker_config.dart';
export 'package:flutter_better_pickers/src/config/picker_labels.dart';
export 'package:flutter_better_pickers/src/config/picker_style.dart';
export 'package:flutter_better_pickers/src/config/picker_theme.dart';
export 'package:flutter_better_pickers/src/custom_picker.dart';
export 'package:flutter_better_pickers/src/telegram_media_picker.dart';
export 'package:flutter_better_pickers/src/tools/media_cache_manager.dart';
export 'package:flutter_better_pickers/src/tools/media_services.dart';
export 'package:flutter_better_pickers/src/widget/global/camera_image_setting.dart';
export 'package:media_manager/media_manager.dart';

/// A stateful widget that allows users to pick media files from their device.
///
/// [FlutterBetterPicker] provides a comprehensive media picker interface with support for:
/// - Multiple media selection (images and videos)
/// - Album/folder navigation
/// - Camera capture integration
/// - Customizable colors, text, and styling
/// - Permission handling
///
/// Example:
/// ```dart
/// FlutterBetterPicker(
///   maxCount: 10,
///   requestType: MyRequestType.image,
///   onDone: (List<AssetEntity> selectedAssets) {
///     // Handle selected assets
///   },
/// )
/// ```
class FlutterBetterPicker extends StatefulWidget {
  final int maxCount;
  final media_services.MyRequestType requestType;
  // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
  // final CameraImageSettings? cameraImageSettings;
  final PickerLabels? labels;
  final PickerStyle? style;

  const FlutterBetterPicker({
    required this.maxCount,
    required this.requestType,
    // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
    // this.cameraImageSettings,
    this.labels,
    this.style,
    super.key,
  });

  static String _getMediaTypeString(media_services.MyRequestType requestType) {
    switch (requestType) {
      case media_services.MyRequestType.image:
        return 'image';
      case media_services.MyRequestType.video:
        return 'video';
      case media_services.MyRequestType.audio:
        return 'audio';
      case media_services.MyRequestType.common:
      case media_services.MyRequestType.all:
        return 'image';
    }
  }

  static Future<List<String>> customPicker({
    required BuildContext context,
    required int maxCount,
    required media_services.MyRequestType requestType,
    Key? key,
    bool showOnlyVideo = true,
    bool showOnlyImage = true,
    PickerLabels? labels,
    PickerStyle? style,
  }) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CustomPicker(
          maxCount: maxCount,
          requestType: requestType,
          showOnlyVideo: showOnlyVideo,
          showOnlyImage: showOnlyImage,
          labels: labels,
          style: style,
          key: key,
        ),
      ),
    );
    return (result != null && result.isNotEmpty) ? result : [];
  }

  static Future<List<String>> bottomSheets({
    required BuildContext context,
    required int maxCount,
    required media_services.MyRequestType requestType,
    Key? key,
    String confirmText = "Send",
    String textEmptyList = "No albums found.",
    Color? confirmButtonColor,
    Color confirmTextColor = Colors.black,
    Color? backgroundColor,
    Color? textEmptyListColor,
    Color? backgroundSnackBarColor,
    Color? dropdownColor,
    // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
    // Widget iconCamera = const Icon(Icons.camera, color: Colors.black),
    TextStyle textStyleDropdown = const TextStyle(
      fontSize: 18,
      color: Colors.black,
    ),
    // CameraImageSettings? cameraImageSettings,
    PickerLabels? labels,
    PickerStyle? style,
  }) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) {
        return BottomSheets(
          maxCount: maxCount,
          requestType: requestType,
          backgroundColor: backgroundColor,
          backgroundSnackBarColor: backgroundSnackBarColor,
          confirmButtonColor: confirmButtonColor,
          confirmText: confirmText,
          confirmTextColor: confirmTextColor,
          key: key,
          textEmptyList: textEmptyList,
          textEmptyListColor: textEmptyListColor,
          dropdownColor: dropdownColor,
          // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
          // iconCamera: iconCamera,
          textStyleDropdown: textStyleDropdown,
          // cameraImageSettings: cameraImageSettings,
          labels: labels,
          style: style,
        );
      },
    );
    return (result != null && result.isNotEmpty) ? result : [];
  }

  static Future<List<String>> scaffoldBottomSheet({
    required BuildContext context,
    required int maxCount,
    required media_services.MyRequestType requestType,
    String confirmText = "Send",
    String textEmptyList = "No albums found.",
    Color? confirmButtonColor,
    Color confirmTextColor = Colors.black,
    Color? backgroundColor,
    Color? textEmptyListColor,
    Color? backgroundSnackBarColor,
    // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
    // CameraImageSettings? cameraImageSettings,
    PickerLabels? labels,
    PickerStyle? style,
  }) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) {
        return ScaffoldBottomSheet(
          maxCount: maxCount,
          requestType: requestType,
          confirmText: confirmText,
          textEmptyList: textEmptyList,
          confirmButtonColor: confirmButtonColor,
          confirmTextColor: confirmTextColor,
          backgroundColor: backgroundColor,
          textEmptyListColor: textEmptyListColor,
          backgroundSnackBarColor: backgroundSnackBarColor,
          // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
          // cameraImageSettings: cameraImageSettings,
          labels: labels,
          style: style,
        );
      },
    );
    return (result != null && result.isNotEmpty) ? result : [];
  }

  static Future<List<String>> bottomSheetImageSelector({
    required BuildContext context,
    required int maxCount,
    required media_services.MyRequestType requestType,
    String confirmText = "Send",
    String textEmptyList = "No albums found.",
    Color? confirmButtonColor,
    Color confirmTextColor = Colors.black,
    Color? backgroundColor,
    Color? textEmptyListColor,
    Color? backgroundSnackBarColor,
    Color? dropdownColor,
    TextStyle textStyleDropdown = const TextStyle(
      fontSize: 18,
      color: Colors.black,
    ),
    // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
    // Widget iconCamera = const Icon(Icons.camera, color: Colors.black),
    Widget? loading,
    // CameraImageSettings? cameraImageSettings,
    PickerLabels? labels,
    PickerStyle? style,
  }) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) {
        return BottomSheetImageSelector(
          maxCount: maxCount,
          requestType: requestType,
          confirmText: confirmText,
          backgroundColor: backgroundColor,
          backgroundSnackBarColor: backgroundSnackBarColor,
          confirmButtonColor: confirmButtonColor,
          confirmTextColor: confirmTextColor,
          textEmptyList: textEmptyList,
          textEmptyListColor: textEmptyListColor,
          textStyleDropdown: textStyleDropdown,
          dropdownColor: dropdownColor,
          // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
          // cameraImageSettings: cameraImageSettings,
          // iconCamera: iconCamera,
          loading: loading,
          labels: labels,
          style: style,
        );
      },
    );
    return (result != null && result.isNotEmpty) ? result : [];
  }

  @override
  State<FlutterBetterPicker> createState() => _FlutterBetterPickerState();

  Future<List<String>> instagram(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FlutterBetterPicker(
          maxCount: maxCount,
          requestType: requestType,
          labels: labels,
          style: style,
          // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
          // cameraImageSettings: cameraImageSettings,
        ),
      ),
    );
    return (result != null && result.isNotEmpty) ? result : [];
  }
}

class _FlutterBetterPickerState extends State<FlutterBetterPicker> {
  late MediaManager _mediaManager;

  List<String> _allMediaPaths = [];
  Map<String, List<String>> _folderMap = {};
  List<String> _folderNames = [];
  bool _isLoading = true;
  // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
  // File? _cameraImage;
  bool _showFolderList = false;

  // استفاده از ValueNotifier برای جلوگیری از rebuild کل صفحه
  final ValueNotifier<List<String>> _filteredMediaPathsNotifier =
      ValueNotifier<List<String>>([]);
  final ValueNotifier<Set<String>> _selectedPathsNotifier =
      ValueNotifier<Set<String>>({});
  final ValueNotifier<String?> _selectedFolderNotifier = ValueNotifier<String?>(
    null,
  );

  @override
  void initState() {
    super.initState();
    _mediaManager = MediaManager();
    _loadMedia();
  }

  @override
  void dispose() {
    _filteredMediaPathsNotifier.dispose();
    _selectedPathsNotifier.dispose();
    _selectedFolderNotifier.dispose();
    super.dispose();
  }

  /// جمع‌آوری همه صفحات یک نوع رسانه به‌صورت لیست مسیرها
  Future<List<String>> _collectAllPaths(MediaType type) async {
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
    return result;
  }

  Future<void> _loadMedia() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final labels = widget.labels ?? PickerLabels.english;
      final mediaTypeStr = FlutterBetterPicker._getMediaTypeString(
        widget.requestType,
      );
      List<String> paths = [];

      switch (mediaTypeStr) {
        case 'image':
          paths = await _collectAllPaths(MediaType.image);
          break;
        case 'video':
          paths = await _collectAllPaths(MediaType.video);
          break;
        case 'audio':
          paths = await _collectAllPaths(MediaType.audio);
          break;
        default:
          paths = await _collectAllPaths(MediaType.image);
      }

      // Group by folder
      final Map<String, List<String>> grouped = {};
      for (var path in paths) {
        final dir = File(path).parent.path;
        final folderName = dir.split('/').last;
        grouped.putIfAbsent(folderName, () => []).add(path);
      }

      if (mounted) {
        _allMediaPaths = paths;
        _folderMap = grouped;
        _folderNames = [labels.allPhotos, ...grouped.keys];
        _selectedFolderNotifier.value = labels.allPhotos;
        _filteredMediaPathsNotifier.value = paths;
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error loading media: $e');
      if (mounted) {
        _allMediaPaths = [];
        _filteredMediaPathsNotifier.value = [];
        setState(() => _isLoading = false);
      }
    }
  }

  void _onFolderChanged(String folder) {
    final labels = widget.labels ?? PickerLabels.english;
    _selectedFolderNotifier.value = folder;
    _showFolderList = false;
    if (folder == labels.allPhotos) {
      _filteredMediaPathsNotifier.value = _allMediaPaths;
    } else {
      _filteredMediaPathsNotifier.value = _folderMap[folder] ?? [];
    }
    setState(() {}); // فقط برای بستن لیست پوشه‌ها
  }

  void _toggleSelection(String path) {
    final currentSet = Set<String>.from(_selectedPathsNotifier.value);
    if (currentSet.contains(path)) {
      currentSet.remove(path);
    } else if (currentSet.length < widget.maxCount) {
      currentSet.add(path);
    }
    _selectedPathsNotifier.value = currentSet;
  }

  // TODO(camera): temporarily disabled because image_picker_master / camera
  // conflict with flutter_saver. Uncomment when the conflict is resolved.
  // Future<void> _pickFromCamera() async {
  //   try {
  //     final imageQuality = widget.cameraImageSettings?.imageQuality;
  //     final pickedFile = await ImagePickerMaster.instance.capturePhoto(
  //       allowCompression: imageQuality != null,
  //       compressionQuality: imageQuality ?? 80,
  //     );
  //
  //     if (pickedFile != null) {
  //       final imageFile = File(pickedFile.path);
  //       setState(() => _cameraImage = imageFile);
  //
  //       final result = await FlutterSaver.saveFile(
  //         bytes: await imageFile.readAsBytes(),
  //         fileName: pickedFile.name,
  //         directory: SaveDirectory.pictures,
  //       );
  //       if (result.success) {
  //         _loadMedia();
  //       }
  //     }
  //   } on PlatformException catch (e) {
  //     debugPrint('PlatformException: $e');
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels ?? PickerLabels.english;
    final style = widget.style ?? PickerStyle.dark;

    return SafeArea(
      child: Scaffold(
        backgroundColor: style.backgroundColor,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: style.appBarColor,
          leading: BackButton(color: style.iconColor),
          centerTitle: true,
          title: Text(
            labels.title,
            style:
                style.titleTextStyle ??
                TextStyle(fontSize: 18, color: style.textColor),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 15.0),
              child: ValueListenableBuilder<Set<String>>(
                valueListenable: _selectedPathsNotifier,
                builder: (context, selectedPaths, child) {
                  return InkResponse(
                    onTap: () {
                      final selectedList = selectedPaths.toList();
                      // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
                      // if (selectedList.isEmpty && _cameraImage != null) {
                      //   selectedList.add(_cameraImage!.path);
                      // }
                      if (selectedList.isNotEmpty) {
                        Navigator.pop(context, selectedList);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: style.snackBarColor,
                            margin: const EdgeInsets.all(15.0),
                            behavior: SnackBarBehavior.floating,
                            shape: BeveledRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            content: Text(labels.noMediaSelected),
                          ),
                        );
                      }
                    },
                    child: Text(
                      labels.confirmButtonText,
                      style:
                          style.buttonTextStyle ??
                          TextStyle(color: style.confirmTextColor),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        body: _isLoading
            ? Center(
                child:
                    style.loadingWidget ??
                    const CircularProgressIndicator.adaptive(),
              )
            : ValueListenableBuilder<List<String>>(
                valueListenable: _filteredMediaPathsNotifier,
                builder: (context, filteredMediaPaths, child) {
                  return CustomScrollView(
                    slivers: [
                      // تصویر ثابت در بالا
                      SliverToBoxAdapter(
                        child: _PreviewImage(
                          // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
                          // cameraImage: _cameraImage,
                          filteredMediaPaths: filteredMediaPaths,
                          requestType: widget.requestType,
                          mediaManager: _mediaManager,
                          selectedPathsNotifier: _selectedPathsNotifier,
                        ),
                      ),
                      // Native pinned sliver avoids custom persistent-header
                      // geometry becoming invalid as the media grid changes.
                      SliverAppBar(
                        pinned: true,
                        floating: false,
                        primary: false,
                        automaticallyImplyLeading: false,
                        toolbarHeight: 60,
                        collapsedHeight: 60,
                        expandedHeight: 60,
                        titleSpacing: 15,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        backgroundColor: style.appBarColor,
                        surfaceTintColor: Colors.transparent,
                        title: ValueListenableBuilder<String?>(
                          valueListenable: _selectedFolderNotifier,
                          builder: (context, selectedFolder, child) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() {
                                  _showFolderList = !_showFolderList;
                                }),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      selectedFolder ?? labels.gallery,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 20,
                                        color: style.textColor,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      _showFolderList
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                      color: style.iconColor,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      // لیست پوشه‌ها یا گرید تصاویر
                      if (_showFolderList)
                        _buildSliverFolderList(labels, style)
                      else if (filteredMediaPaths.isEmpty)
                        SliverFillRemaining(
                          child: Center(
                            child: Text(
                              labels.noAlbumsFound,
                              style:
                                  style.emptyListTextStyle ??
                                  TextStyle(color: style.emptyListTextColor),
                            ),
                          ),
                        )
                      else
                        _buildSliverGrid(filteredMediaPaths, style),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _buildSliverFolderList(PickerLabels labels, PickerStyle style) {
    return ValueListenableBuilder<String?>(
      valueListenable: _selectedFolderNotifier,
      builder: (context, selectedFolder, child) {
        return SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final folder = _folderNames[index];
            final count = folder == labels.allPhotos
                ? _allMediaPaths.length
                : (_folderMap[folder]?.length ?? 0);
            final isSelected = folder == selectedFolder;

            return _FolderListItem(
              folder: folder,
              count: count,
              isSelected: isSelected,
              allMediaPaths: _allMediaPaths,
              folderMap: _folderMap,
              textColor: style.textColor,
              iconSelectedColor: style.primaryColor,
              requestType: widget.requestType,
              mediaManager: _mediaManager,
              onTap: () => _onFolderChanged(folder),
              labels: labels,
            );
          }, childCount: _folderNames.length),
        );
      },
    );
  }

  Widget _buildSliverGrid(List<String> filteredMediaPaths, PickerStyle style) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: style.gridCrossAxisCount,
        mainAxisSpacing: style.gridSpacing,
        crossAxisSpacing: style.gridSpacing,
      ),
      delegate: SliverChildBuilderDelegate((context, index) {
        final path = filteredMediaPaths[index];
        return _GridItem(
          key: ValueKey(path),
          path: path,
          selectedPathsNotifier: _selectedPathsNotifier,
          requestType: widget.requestType,
          mediaManager: _mediaManager,
          onTap: () => _toggleSelection(path),
          style: style,
        );
      }, childCount: filteredMediaPaths.length),
    );
  }
}

// Preview بالای صفحه: آخرین تصویرِ انتخاب‌شده را نشان می‌دهد.
class _PreviewImage extends StatelessWidget {
  // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
  // final File? cameraImage;
  final List<String> filteredMediaPaths;
  final media_services.MyRequestType requestType;
  final MediaManager mediaManager;
  final ValueNotifier<Set<String>> selectedPathsNotifier;

  const _PreviewImage({
    // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
    // required this.cameraImage,
    required this.filteredMediaPaths,
    required this.requestType,
    required this.mediaManager,
    required this.selectedPathsNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return SizedBox(
      height: size.height * 0.40,
      width: size.width,
      child: ValueListenableBuilder<Set<String>>(
        valueListenable: selectedPathsNotifier,
        builder: (context, selected, child) {
          // اولویت با آخرین موردِ انتخاب‌شده است؛ سپس عکس دوربین؛ سپس اولین
          // موردِ گالری. کلید بر اساس مسیر می‌گذاریم تا با تغییر انتخاب،
          // پیش‌نمایش دقیقاً همان تصویر را بارگذاری کند (نه یک تصویر دیگر).
          if (selected.isNotEmpty) {
            final path = selected.last;
            return _MediaPreview(
              key: ValueKey('preview_$path'),
              path: path,
              requestType: requestType,
              mediaManager: mediaManager,
              fit: BoxFit.cover,
            );
          }
          // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
          // if (cameraImage != null) {
          //   return Image.file(
          //     cameraImage!,
          //     fit: BoxFit.cover,
          //     width: size.width,
          //   );
          // }
          if (filteredMediaPaths.isNotEmpty) {
            return _MediaPreview(
              key: ValueKey('preview_${filteredMediaPaths.first}'),
              path: filteredMediaPaths.first,
              requestType: requestType,
              mediaManager: mediaManager,
              fit: BoxFit.cover,
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// Widget جداگانه برای هر آیتم پوشه - فقط خودش rebuild میشه
class _FolderListItem extends StatelessWidget {
  final String folder;
  final int count;
  final bool isSelected;
  final List<String> allMediaPaths;
  final Map<String, List<String>> folderMap;
  final Color textColor;
  final Color iconSelectedColor;
  final media_services.MyRequestType requestType;
  final MediaManager mediaManager;
  final VoidCallback onTap;
  final PickerLabels labels;

  const _FolderListItem({
    required this.folder,
    required this.count,
    required this.isSelected,
    required this.allMediaPaths,
    required this.folderMap,
    required this.textColor,
    required this.iconSelectedColor,
    required this.requestType,
    required this.mediaManager,
    required this.onTap,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: Colors.grey[800],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: folder == labels.allPhotos && allMediaPaths.isNotEmpty
              ? _MediaPreview(
                  path: allMediaPaths.first,
                  requestType: requestType,
                  mediaManager: mediaManager,
                )
              : (folderMap[folder]?.isNotEmpty == true
                    ? _MediaPreview(
                        path: folderMap[folder]!.first,
                        requestType: requestType,
                        mediaManager: mediaManager,
                      )
                    : const Icon(Icons.folder, color: Colors.white)),
        ),
      ),
      title: Text(
        folder,
        style: TextStyle(
          color: textColor,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        '$count items',
        style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 12),
      ),
      trailing: isSelected ? Icon(Icons.check, color: iconSelectedColor) : null,
      onTap: onTap,
    );
  }
}

// Widget جداگانه برای هر آیتم گرید - فقط خودش rebuild میشه
class _GridItem extends StatelessWidget {
  final String path;
  final ValueNotifier<Set<String>> selectedPathsNotifier;
  final media_services.MyRequestType requestType;
  final MediaManager mediaManager;
  final VoidCallback onTap;
  final PickerStyle style;

  const _GridItem({
    super.key,
    required this.path,
    required this.selectedPathsNotifier,
    required this.requestType,
    required this.mediaManager,
    required this.onTap,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned.fill(
            child: _MediaPreview(
              path: path,
              requestType: requestType,
              mediaManager: mediaManager,
            ),
          ),
          ValueListenableBuilder<Set<String>>(
            valueListenable: selectedPathsNotifier,
            builder: (context, selectedPaths, child) {
              final isSelected = selectedPaths.contains(path);
              final selectedIndex = isSelected
                  ? selectedPaths.toList().indexOf(path) + 1
                  : 0;

              return Stack(
                children: [
                  Container(
                    color: isSelected
                        ? style.selectionOverlayColor
                        : Colors.transparent,
                  ),
                  if (isSelected)
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Container(
                        decoration: BoxDecoration(
                          color: style.selectionBadgeColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          "$selectedIndex",
                          style: TextStyle(
                            color: style.confirmTextColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// Widget جداگانه برای پیش‌نمایش رسانه
class _MediaPreview extends StatefulWidget {
  final String path;
  final media_services.MyRequestType requestType;
  final MediaManager mediaManager;
  final BoxFit fit;

  const _MediaPreview({
    super.key,
    required this.path,
    required this.requestType,
    required this.mediaManager,
    this.fit = BoxFit.cover,
  });

  @override
  State<_MediaPreview> createState() => _MediaPreviewState();
}

class _MediaPreviewState extends State<_MediaPreview> {
  Future<String?>? _future;

  @override
  void initState() {
    super.initState();
    _initFuture();
  }

  @override
  void didUpdateWidget(_MediaPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path ||
        oldWidget.requestType != widget.requestType) {
      _initFuture();
    }
  }

  void _initFuture() {
    final mediaTypeStr = FlutterBetterPicker._getMediaTypeString(
      widget.requestType,
    );
    if (mediaTypeStr == 'image') {
      _future = widget.mediaManager.getThumbnail(
        uriOrPath: widget.path,
        kind: 'image',
      );
    } else if (mediaTypeStr == 'video') {
      _future = widget.mediaManager.getThumbnail(
        uriOrPath: widget.path,
        kind: 'video',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaTypeStr = FlutterBetterPicker._getMediaTypeString(
      widget.requestType,
    );

    return FutureBuilder<String?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return Container(
            color: Colors.grey[300],
            child: Icon(
              mediaTypeStr == 'video' ? Icons.video_file : Icons.image,
              color: Colors.grey,
            ),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.file(
                File(snapshot.data!),
                fit: widget.fit,
                filterQuality: FilterQuality.low,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey[300],
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
              if (mediaTypeStr == 'video')
                const Positioned(
                  bottom: 4,
                  right: 4,
                  child: Icon(Icons.play_arrow, color: Colors.white, size: 16),
                ),
            ],
          );
        }
        return Container(
          color: Colors.grey[300],
          child: const Icon(Icons.file_present, color: Colors.grey),
        );
      },
    );
  }
}
