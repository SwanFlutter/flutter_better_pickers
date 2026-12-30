//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <flutter_saver/flutter_saver_plugin_c_api.h>
#include <path_provider_master/path_provider_master_plugin_c_api.h>
#include <permission_handler_windows/permission_handler_windows_plugin.h>
#include <permission_master/permission_master_plugin_c_api.h>

void RegisterPlugins(flutter::PluginRegistry* registry) {
  FlutterSaverPluginCApiRegisterWithRegistrar(
      registry->GetRegistrarForPlugin("FlutterSaverPluginCApi"));
  PathProviderMasterPluginCApiRegisterWithRegistrar(
      registry->GetRegistrarForPlugin("PathProviderMasterPluginCApi"));
  PermissionHandlerWindowsPluginRegisterWithRegistrar(
      registry->GetRegistrarForPlugin("PermissionHandlerWindowsPlugin"));
  PermissionMasterPluginCApiRegisterWithRegistrar(
      registry->GetRegistrarForPlugin("PermissionMasterPluginCApi"));
}
