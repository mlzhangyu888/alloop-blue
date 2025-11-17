
import 'al_ble_platform_interface.dart';

class AlBle {
  Future<String?> getPlatformVersion() {
    return AlBlePlatform.instance.getPlatformVersion();
  }
}
