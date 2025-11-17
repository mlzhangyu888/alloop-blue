import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'al_ble_method_channel.dart';

abstract class AlBlePlatform extends PlatformInterface {
  /// Constructs a AlBlePlatform.
  AlBlePlatform() : super(token: _token);

  static final Object _token = Object();

  static AlBlePlatform _instance = MethodChannelAlBle();

  /// The default instance of [AlBlePlatform] to use.
  ///
  /// Defaults to [MethodChannelAlBle].
  static AlBlePlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [AlBlePlatform] when
  /// they register themselves.
  static set instance(AlBlePlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
