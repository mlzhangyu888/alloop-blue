#ifndef FLUTTER_PLUGIN_AL_BLE_PLUGIN_H_
#define FLUTTER_PLUGIN_AL_BLE_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

namespace al_ble {

class AlBlePlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  AlBlePlugin();

  virtual ~AlBlePlugin();

  // Disallow copy and assign.
  AlBlePlugin(const AlBlePlugin&) = delete;
  AlBlePlugin& operator=(const AlBlePlugin&) = delete;

  // Called when a method is called on this plugin's channel from Dart.
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
};

}  // namespace al_ble

#endif  // FLUTTER_PLUGIN_AL_BLE_PLUGIN_H_
