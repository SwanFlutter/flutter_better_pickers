/// The camera lens to use when capturing an image.
enum CameraDevice { rear, front }

/// The `CameraImageSettings` class provides configurable settings
/// for capturing images from the device's camera.
///
/// `image_picker_master` supports [imageQuality], but does not currently apply
/// [preferredCameraDevice], [maxWidth], or [maxHeight]. Those values are kept
/// for API compatibility.
///
/// ### Constructor Parameters:
///
/// - `imageQuality`: Defines the quality of the captured image.
///   - Value: `int` (0-100, default: null)
///   - Higher values produce better quality images, but result in larger file sizes.
///
/// - `preferredCameraDevice`: Specifies whether to use the front or rear camera.
///   - Value: `CameraDevice` (default: `CameraDevice.rear`)
///   - Can be set to `CameraDevice.front` for front-facing camera.
///
/// - `maxWidth`: Sets the maximum width for the captured image.
///   - Value: `double` (default: null)
///   - Images wider than this value will be resized to fit.
///
/// - `maxHeight`: Sets the maximum height for the captured image.
///   - Value: `double` (default: null)
///   - Images taller than this value will be resized to fit.
///
/// ### Example Usage:
///
/// ```dart
/// CameraImageSettings imageSettings = CameraImageSettings(
///   imageQuality: 90,
///   preferredCameraDevice: CameraDevice.front,
///   maxWidth: 1024,
///   maxHeight: 1024,
/// );
/// ```
///
/// This class is particularly useful when you need to balance image quality and file size,
/// or when you need to ensure consistent image dimensions across different devices.
class CameraImageSettings {
  final int? imageQuality;
  final CameraDevice preferredCameraDevice;
  final double? maxWidth;
  final double? maxHeight;

  CameraImageSettings({
    this.imageQuality,
    this.preferredCameraDevice = CameraDevice.rear,
    this.maxWidth,
    this.maxHeight,
  });
}
