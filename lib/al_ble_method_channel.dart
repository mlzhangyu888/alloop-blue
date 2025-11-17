import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'al_ble_platform_interface.dart';

/// An implementation of [AlBlePlatform] that uses method channels.
class MethodChannelAlBle extends AlBlePlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('al_ble');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
