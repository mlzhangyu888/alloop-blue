import 'package:flutter_test/flutter_test.dart';
import 'package:al_ble/al_ble.dart';
import 'package:al_ble/al_ble_platform_interface.dart';
import 'package:al_ble/al_ble_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockAlBlePlatform
    with MockPlatformInterfaceMixin
    implements AlBlePlatform {

  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final AlBlePlatform initialPlatform = AlBlePlatform.instance;

  test('$MethodChannelAlBle is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelAlBle>());
  });

  test('getPlatformVersion', () async {
    AlBle alBlePlugin = AlBle();
    MockAlBlePlatform fakePlatform = MockAlBlePlatform();
    AlBlePlatform.instance = fakePlatform;

    expect(await alBlePlugin.getPlatformVersion(), '42');
  });
}
