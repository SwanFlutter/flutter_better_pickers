// ignore_for_file: must_be_immutable

// TODO(camera): temporarily disabled because camera / image_picker_master
// conflict with flutter_saver. Uncomment when the conflict is resolved.
// import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_better_pickers/flutter_better_pickers.dart';
// TODO(camera): only used by the camera capture flow; restore with _pickFromCamera.
// import 'package:flutter_better_pickers/src/tools/media_manager_wrapper.dart';
import 'package:flutter_better_pickers/src/widget/telegram/gallery_thumb.dart';
// import 'package:flutter_saver/flutter_saver.dart';
// import 'package:image_picker_master/image_picker_master.dart';
import 'package:material_ui/material_ui.dart';

class DefultBuilderWidget extends StatefulWidget {
  final TelegramMediaPickers widget;

  /// کسر بازشدن شیت (فقط در عبور از آستانهٔ ۰٫۹ تغییر می‌کند؛ نه هر فریم درگ).
  final ValueListenable<double> sizeListenable;

  /// تصاویر آلبوم انتخاب‌شدهٔ فعلی.
  final ValueListenable<List<String>> assetsListenable;

  /// مسیر آلبوم انتخاب‌شدهٔ فعلی (برای عنوان هدر).
  final ValueListenable<String?> selectedAlbumListenable;

  /// آیا اسکن دستگاه هنوز در حال انجام است.
  final ValueListenable<bool> loadingListenable;

  final ScrollController controller;
  final OnMediaPicked onMediaPicked;
  final OverlayEntry overlayEntry;
  final VoidCallback toggleSheet;
  final Future<void> Function({BuildContext? context}) loadAlbums;
  // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
  // final bool isRealCameraView;

  const DefultBuilderWidget({
    super.key,
    required this.widget,
    required this.sizeListenable,
    required this.assetsListenable,
    required this.selectedAlbumListenable,
    required this.loadingListenable,
    required this.controller,
    required this.onMediaPicked,
    required this.toggleSheet,
    required this.overlayEntry,
    required this.loadAlbums,
    // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
    // required this.isRealCameraView,
  });

  @override
  State<DefultBuilderWidget> createState() => _DefultBuilderWidgetState();
}

class _DefultBuilderWidgetState extends State<DefultBuilderWidget>
    with AutomaticKeepAliveClientMixin {
  /// انتخاب‌ها در یک نوتیفایر نگه داشته می‌شوند تا با لمس هر تایل فقط همان
  /// تایل و دکمهٔ ارسال بازسازی شوند، نه کل گرید.
  final ValueNotifier<List<String>> _selectedNotifier =
      ValueNotifier<List<String>>([]);

  PickerLabels get _labels => widget.widget.labels ?? const PickerLabels();
  PickerStyle get _style => widget.widget.style ?? const PickerStyle();

  @override
  void dispose() {
    _selectedNotifier.dispose();
    super.dispose();
  }

  void _sendSelectedFiles() {
    widget.onMediaPicked(_selectedNotifier.value, null);
  }

  void _toggleSelection(String assetPath) {
    final current = List<String>.from(_selectedNotifier.value);
    if (current.contains(assetPath)) {
      current.remove(assetPath);
    } else if (current.length < widget.widget.maxCountPickMedia) {
      current.add(assetPath);
    }
    _selectedNotifier.value = current;
  }

  // TODO(camera): temporarily disabled because image_picker_master / camera
  // conflict with flutter_saver. Uncomment when the conflict is resolved.
  // Future<void> _pickFromCamera() async {
  //   try {
  //     final imageQuality = widget.widget.cameraImageSettings?.imageQuality;
  //     final pickedFile = await ImagePickerMaster.instance.capturePhoto(
  //       allowCompression: imageQuality != null,
  //       compressionQuality: imageQuality ?? 80,
  //     );
  //
  //     if (pickedFile != null) {
  //       final result = await FlutterSaver.saveFile(
  //         bytes: await File(pickedFile.path).readAsBytes(),
  //         fileName: pickedFile.name,
  //         directory: SaveDirectory.pictures,
  //       );
  //       if (result.success) {
  //         // New capture invalidates the cached image scan.
  //         MediaManagerWrapper.invalidatePathCache();
  //         await widget.loadAlbums();
  //       }
  //     }
  //   } catch (e) {
  //     debugPrint('Error picking image: $e');
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Stack(
      children: [
        // پس‌زمینهٔ شیت (رنگ تیرهٔ تلگرام از طریق تم). گوشه‌های گرد بالا در
        // _SheetSurface اعمال می‌شوند تا این‌جا نیازی به Clip اضافه نباشد.
        Positioned.fill(child: ColoredBox(color: _style.backgroundColor)),
        Positioned.fill(child: _buildContent()),
        // دستگیرهٔ کشیدن شیت (فقط وقتی تمام‌صفحه نیست) — شبیه تلگرام.
        _buildDragHandle(),
        // دکمهٔ ارسال شناور (وقتی موردی انتخاب شده باشد).
        _buildSendButton(context),
      ],
    );
  }

  Widget _buildContent() {
    return ValueListenableBuilder<List<String>>(
      valueListenable: widget.assetsListenable,
      builder: (context, assets, _) {
        if (assets.isEmpty) {
          return ValueListenableBuilder<bool>(
            valueListenable: widget.loadingListenable,
            builder: (context, isLoading, _) {
              return Center(
                child: isLoading
                    ? _style.loadingWidget ??
                          const CircularProgressIndicator.adaptive()
                    : Text(
                        _labels.noMediaFound,
                        style:
                            _style.emptyListTextStyle ??
                            TextStyle(
                              color: _style.emptyListTextColor,
                              fontSize: 18,
                            ),
                      ),
              );
            },
          );
        }
        return _buildGrid(assets);
      },
    );
  }

  Widget _buildGrid(List<String> assets) {
    // padding بالا/پایین فقط وقتی شیت بین نیمه و تمام‌صفحه جابه‌جا شد عوض می‌شود
    // (sizeListenable فقط در عبور از آستانه نوتیفای می‌دهد)، پس حین اسکرول
    // هیچ بازسازی‌ای برای گرید رخ نمی‌دهد.
    return ValueListenableBuilder<double>(
      valueListenable: widget.sizeListenable,
      builder: (context, size, _) {
        final isExpanded = size > 0.9;
        final width = MediaQuery.sizeOf(context).width;
        final cellSize = (width - 4) / 3;
        final featuredCount = (assets.length - 1).clamp(0, 4);
        final remainingStart = 1 + featuredCount;
        return CustomScrollView(
          controller: widget.controller,
          scrollCacheExtent: const ScrollCacheExtent.pixels(480),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                top: isExpanded ? 60 : 28,
                bottom: isExpanded ? 28 : 86,
              ),
              sliver: SliverList.list(
                children: [
                  if (!isExpanded && assets.isNotEmpty)
                    _buildRecentMediaRow(assets, cellSize, featuredCount),
                  if (isExpanded || remainingStart < assets.length)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      addAutomaticKeepAlives: false,
                      addRepaintBoundaries: true,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 2,
                            mainAxisSpacing: 2,
                          ),
                      itemCount: isExpanded
                          ? assets.length
                          : assets.length - remainingStart,
                      itemBuilder: (context, index) => _mediaTile(
                        assets[isExpanded ? index : remainingStart + index],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecentMediaRow(
    List<String> assets,
    double cellSize,
    int featuredCount,
  ) {
    final featureHeight = cellSize * 2 + 2;
    return SizedBox(
      height: featureHeight,
      child: Row(
        children: [
          SizedBox(
            width: cellSize,
            height: featureHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _mediaTile(assets.first),
                const Positioned(
                  top: 10,
                  right: 10,
                  child: IgnorePointer(
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 25,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
              ),
              itemCount: featuredCount,
              itemBuilder: (context, index) => _mediaTile(assets[index + 1]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mediaTile(String assetPath) => _MediaTile(
    key: ValueKey(assetPath),
    assetPath: assetPath,
    selectedNotifier: _selectedNotifier,
    accentColor: _style.primaryColor,
    onTap: () => _toggleSelection(assetPath),
  );

  /// دستگیرهٔ کوچک بالای شیت در حالت نیمه‌باز (مثل تلگرام).
  Widget _buildDragHandle() {
    return ValueListenableBuilder<double>(
      valueListenable: widget.sizeListenable,
      builder: (context, size, _) {
        final visible = size <= 0.9;
        return Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !visible,
            child: AnimatedOpacity(
              opacity: visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 180),
              child: Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // TODO(camera): دکمهٔ دوربین در هدرِ حالت نیمه‌باز قبلاً کنار عنوان آلبوم بود؛
  // پس از رفع تداخل flutter_saver دوباره فعال شود:
  // const SizedBox(width: 8),
  // IconButton(
  //   onPressed: _pickFromCamera,
  //   icon: const Icon(Icons.camera_alt, color: Colors.white),
  // ),

  // TODO(camera): temporarily disabled until the flutter_saver conflict is resolved.
  // Widget _buildCameraTile() {
  //   return GestureDetector(
  //     onTap: _pickFromCamera,
  //     child: Container(
  //       color: _style.primaryColor.withValues(alpha: 0.3),
  //       child: Center(
  //         child: Icon(
  //           Icons.camera_alt_outlined,
  //           size: 40,
  //           color: theme.colorScheme.onPrimary,
  //         ),
  //       ),
  //     ),
  //   );
  // }

  Widget _buildSendButton(BuildContext context) {
    return ValueListenableBuilder<List<String>>(
      valueListenable: _selectedNotifier,
      builder: (context, selected, child) {
        if (selected.isEmpty) return const SizedBox.shrink();
        return ValueListenableBuilder<double>(
          valueListenable: widget.sizeListenable,
          builder: (context, size, _) {
            final isExpanded = size > 0.9;
            return Positioned(
              // در حالت نیمه‌باز بالای نوار تب شناور می‌نشیند و در حالت
              // تمام‌صفحه به گوشهٔ پایین صفحه نزدیک می‌شود.
              bottom: isExpanded ? 24 : 80,
              right: 16,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  InkResponse(
                    onTap: () {
                      _sendSelectedFiles();
                      widget.toggleSheet();
                    },
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: _style.primaryColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      alignment: Alignment.center,
                      constraints: const BoxConstraints(
                        minWidth: 22,
                        minHeight: 22,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF17212B),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: _style.primaryColor,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '${selected.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}

/// یک تایل گالری: بندانگشتی سبک + نشانگر انتخابِ حلقه‌ای‌شکل (استایل تلگرام).
/// نشانگر به نوتیفایر انتخاب گوش می‌دهد تا تغییر انتخاب فقط همین لایهٔ کوچک را
/// بازسازی کند و تصویر/سایر تایل‌ها دست‌نخورده بمانند.
class _MediaTile extends StatelessWidget {
  final String assetPath;
  final ValueNotifier<List<String>> selectedNotifier;
  final Color accentColor;
  final VoidCallback onTap;

  const _MediaTile({
    super.key,
    required this.assetPath,
    required this.selectedNotifier,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // بندانگشتی کوچک (۲۵۶px) با کیفیت پایین برای رمزگشایی ارزان‌تر.
          GalleryThumb(path: assetPath, kind: 'image', cacheWidth: 256),
          ValueListenableBuilder<List<String>>(
            valueListenable: selectedNotifier,
            builder: (context, selected, _) {
              final index = selected.indexOf(assetPath);
              final isSelected = index >= 0;
              return IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (isSelected)
                      ColoredBox(color: accentColor.withValues(alpha: 0.28)),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: isSelected
                          ? Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: accentColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  height: 1.0,
                                ),
                              ),
                            )
                          : Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.22),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.6,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
