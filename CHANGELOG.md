## 0.3.0

* **Telegram picker UI:**
  * Updated the gallery sheet layout with a taller initial view, a featured media
    tile, a full-screen album header, and a floating tab bar.
  * Added Android back-button handling so the back action closes the open picker
    before leaving the current screen.
  * Improved tab contrast: inactive icons are white and the active tab uses the
    configured tab indicator color.
* **Theming:**
  * Scoped the Telegram picker theme to each picker instance.
  * Separated picker background colors from accent colors and applied the
    configured style to picker surfaces, menus, and media tabs.
* **Instagram picker:**
  * Replaced the custom pinned header sliver with Flutter's `SliverAppBar` to
    avoid invalid sliver geometry during layout.

## 0.2.0

* **Platform support / dependencies:**
  * Replaced `external_path_ios_mac` (iOS/macOS-only) and `native_android_path`
    (Android-only) with `path_provider_master` (all platforms). Having both of the
    old, mutually-exclusive packages as hard dependencies produced an empty
    platform intersection, so pub.dev reported "supports 0 of 6 platforms". The
    package now resolves Android + iOS.
  * `getDirectoryPaths()` and `MediaServices.loadAlbums()` are reimplemented on top
    of `path_provider_master`, so public-directory access now works cross-platform.
  * Removed the unused `getPublicDirectories` helper and its `DirectoryType`
    dependency.

* **UI fixes:**
  * Fixed `ListTile` background/ink assertion in the audio, file and archive lists
    by painting on a `Material` instead of a colored `Container`.
  * Fixed the Telegram bottom-bar active tab being invisible (its tint matched the
    bar background); the selected tab is now highlighted with contrast.
  * The Instagram picker top preview now follows the most recently selected image
    (falls back to the camera capture, then the first gallery item) instead of
    always showing the first photo.

## 0.1.0

* **Performance (Telegram picker rewrite):**
  * Rewrote `TelegramMediaPickers` around `ValueNotifier`s so switching tabs or
    albums rebuilds only the affected part instead of the whole overlay/backdrop.
  * Fixed a scroll-listener leak where a new listener was added on every rebuild
    of the draggable sheet.
  * Thumbnails now load through a new path-based, LRU-bounded, concurrency-limited
    loader (`MediaManagerWrapper.getThumbnailPath`). Previews are drawn with
    `Image.file(cacheWidth: ...)` instead of caching decoded bytes, keeping RAM
    flat across thousands of items and removing the memory overflow/lag.
  * Image path scans are cached per media type (`invalidatePathCache`) so
    re-opening the sheet or switching albums no longer re-scans the device.
  * Grid tiles are wrapped in `RepaintBoundary`; selection is driven by a notifier
    so tapping a tile only repaints that tile and the send button.
  * `MediaLoadingQueue` no longer busy-waits (polling); duplicate requests share a
    single in-flight future.

* **Fixes:**
  * Fixed compile errors in `TelegramMediaPickers` (undefined `_SheetTab` and
    `isFile`/`isVideo`/`isAudio` from an unfinished refactor).
  * Album switching in the Telegram sheet now updates the grid reliably.

## 0.0.8

* **Breaking Changes:**
  * Refactored all picker widgets to use `PickerLabels` and `PickerStyle` for better consistency.
  * Deprecated individual styling properties in favor of centralized `style` parameter.
  * Deprecated individual text properties in favor of centralized `labels` parameter.

* **New Features:**
  * Added 8 new languages to `PickerLabels`: Spanish, Italian, Russian, Turkish, Chinese (Simplified), Japanese, Korean, and Hindi.
  * Added comprehensive documentation to all picker widgets (`ScaffoldBottomSheet`, `CustomPicker`, `BottomSheets`, `BottomSheetImageSelector`).
  * All deprecated properties now have `@deprecated` annotations with migration guidance.

* **Improvements:**
  * Improved code maintainability by centralizing styling and localization.
  * Enhanced developer experience with detailed inline documentation and examples.
  * Better separation of concerns between UI styling and business logic.

* **Migration Guide:**
  * Replace individual color/text properties with `labels` and `style` parameters.
  * Use predefined styles: `PickerStyle.light`, `PickerStyle.dark`, `PickerStyle.telegram`, `PickerStyle.instagram`, `PickerStyle.whatsapp`.
  * Use predefined labels: `PickerLabels.english`, `PickerLabels.persian`, `PickerLabels.arabic`, etc.

## 0.0.7

* Update README.md


## 0.0.6

* Fix bug.

## 0.0.5

* **Maintenance:**
  * Bumped `permission_handler` to ^12.0.1.
  * Bumped `camera` to ^0.11.3.
  * Bumped `lucide_icons_flutter` to ^3.1.8.
  * Declared Android/iOS platform support in `pubspec.yaml`.


## 0.0.4

* **New Features:**
  * Added comprehensive theming system (`PickerTheme`) for consistent styling across all pickers.
  * Added `PickerStyle` for complete UI customization (colors, text styles, icons).
  * Added `PickerLabels` for internationalization (English, Persian, Arabic, German, French).
  * Added `MediaManagerConfig` for performance tuning and isolate configuration.
  * Added camera icon as the first grid item in TelegramMediaPickers.

* **Performance Improvements:**
  * Implemented `MediaCacheManager` with LRU eviction for efficient memory usage.
  * Implemented `MediaLoadingQueue` with concurrent operation limiting.
  * Optimized image loading with Flutter's built-in caching (`Image.file`).
  * Added in-memory caching for video thumbnails.
  * Enabled isolate support for heavy operations.

* **Bug Fixes:**
  * Fixed `RenderFlex overflow` error in TelegramMediaPickers bottom bar.
  * Fixed album selection dropdown appearing behind the sheet.
  * Fixed File and Audio screens using wrong background color (now uses theme).
  * Fixed toggle logic for File/Video/Audio buttons.
  * Fixed duplicate dropdown in expanded state.
  * Updated SDK to ^3.10.0.


## 0.0.3

* Fix bug.


## 0.0.1

* Add initial release.
