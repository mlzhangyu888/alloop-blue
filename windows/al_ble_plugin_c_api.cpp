#include "include/al_ble/al_ble_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "al_ble_plugin.h"

void AlBlePluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  al_ble::AlBlePlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
