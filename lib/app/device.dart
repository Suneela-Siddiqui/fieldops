import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

/// A photo taken with the camera or chosen from the library.
class PickedPhoto {
  final String name;
  final double sizeMb;

  /// The image itself; null for simulated photos.
  final Uint8List? bytes;

  const PickedPhoto(this.name, this.sizeMb, [this.bytes]);
}

/// What FieldOps asks of the phone (PRACFIELD-48): photos, calls and maps.
///
/// [PluginDevice] uses the real camera, dialer and maps app. Tests and
/// demos use [SimulatedDevice], which answers straight away.
abstract class DeviceActions {
  const DeviceActions();

  /// Null when the user cancels.
  Future<PickedPhoto?> pickPhoto({required bool camera});

  /// Opens the dialer. False when the device can't place calls.
  Future<bool> call(String phone);

  /// Starts an email to [address]. False when there is no email app.
  Future<bool> email(String address);

  /// Opens the maps app on [address]. False when nothing can show it.
  Future<bool> openMaps(String address);
}

class PluginDevice extends DeviceActions {
  PluginDevice();

  final _picker = ImagePicker();

  @override
  Future<PickedPhoto?> pickPhoto({required bool camera}) async {
    // Large enough to read a serial plate, small enough to send on site.
    final file = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2400,
      imageQuality: 82,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedPhoto(file.name, double.parse((bytes.length / (1024 * 1024)).toStringAsFixed(1)), bytes);
  }

  @override
  Future<bool> call(String phone) => _launch(telUri(phone));

  @override
  Future<bool> email(String address) => _launch(Uri(scheme: 'mailto', path: address));

  @override
  Future<bool> openMaps(String address) => _launch(mapsUri(address, defaultTargetPlatform));

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

/// tel: link without spaces, which some dialers reject.
Uri telUri(String phone) => Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^0-9+]'), ''));

/// Apple Maps on iOS, the user's chosen maps app on Android, Google Maps on
/// the web.
Uri mapsUri(String address, TargetPlatform platform) => switch (platform) {
      TargetPlatform.iOS => Uri.https('maps.apple.com', '/', {'q': address}),
      TargetPlatform.android when !kIsWeb => Uri(scheme: 'geo', path: '0,0', queryParameters: {'q': address}),
      _ => Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address}),
    };

/// Answers without touching the device: numbered photos, and calls and
/// maps that report they could not open (so the app falls back to copying).
class SimulatedDevice extends DeviceActions {
  SimulatedDevice();

  int _next = 4471;
  final List<String> launched = [];

  @override
  Future<PickedPhoto?> pickPhoto({required bool camera}) async => PickedPhoto('IMG_${_next++}.jpg', 2.4);

  @override
  Future<bool> call(String phone) async {
    launched.add(telUri(phone).toString());
    return false;
  }

  @override
  Future<bool> email(String address) async {
    launched.add('mailto:$address');
    return false;
  }

  @override
  Future<bool> openMaps(String address) async {
    launched.add(address);
    return false;
  }
}

/// Makes [DeviceActions] available below the app.
class DeviceScope extends InheritedWidget {
  final DeviceActions device;

  const DeviceScope({super.key, required this.device, required super.child});

  static DeviceActions of(BuildContext context) => context.getInheritedWidgetOfExactType<DeviceScope>()!.device;

  @override
  bool updateShouldNotify(DeviceScope old) => device != old.device;
}
