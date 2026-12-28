import 'dart:io' show Platform, exit;

import 'package:PiliPlus/common/constants.dart';
import 'package:PiliPlus/utils/android/bindings.g.dart';
import 'package:PiliPlus/utils/id_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding, Size;
import 'package:nativeapi/nativeapi.dart' as nativeapi show Size;
import 'package:win32/win32.dart' as kernel32;

abstract final class DeviceUtils {
  static final int sdkInt = AndroidHelper.sdkInt();

  static final isChromeOS = Platform.isAndroid && AndroidHelper.isChromeOS;

  /// 真实设备型号（仅移动端采集，桌面端留空，避免传字面量 'android' 触发推荐降级）
  static String deviceModel = '';

  /// 设备基带/系统构建标识，用于本地按官方算法派生 fp_local
  static String deviceBand = '';

  /// 单次启动内稳定的 8 位十六进制 session_id
  static final String sessionId = IdUtils.genSessionId();

  static String get appUserAgent => deviceModel.isEmpty
      ? Constants.userAgentApp
      : Constants.buildUserAgentApp(deviceModel);

  static Future<void> initDeviceInfo() async {
    try {
      if (Platform.isAndroid) {
        final info = await DeviceInfoPlugin().androidInfo;
        final model = info.model.trim();
        if (model.isNotEmpty && model.toLowerCase() != 'android') {
          deviceModel = model;
        }
        deviceBand = info.id;
      } else if (Platform.isIOS) {
        final info = await DeviceInfoPlugin().iosInfo;
        final machine = info.utsname.machine.trim();
        if (machine.isNotEmpty) {
          deviceModel = machine;
        }
        deviceBand = info.systemVersion;
      }
    } catch (_) {}
  }

  static bool get isTablet {
    return size.shortestSide >= 600;
  }

  static Size get size {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    return view.physicalSize / view.devicePixelRatio;
  }

  static String get platformName => PlatformUtils.isDesktop
      ? 'desktop'
      : isTablet
      ? 'pad'
      : 'phone';

  static void exitApp() {
    if (Platform.isWindows) {
      // flutter_inappwebview
      // 6.2.0-beta.2+ https://github.com/pichillilorenzo/flutter_inappwebview/issues/2482
      // 6.1.5 https://github.com/pichillilorenzo/flutter_inappwebview/issues/2512#issuecomment-3031039587
      final hProcess = kernel32.GetCurrentProcess();
      kernel32.TerminateProcess(hProcess, 0);
    } else {
      exit(0);
    }
  }

  // Linux 的 workArea 不含顶栏、窗口间隙与标题栏，固定 400×720 的最小
  // 尺寸会把窗口顶出屏幕（Wayland 平铺合成器尤其明显）。其余平台维持原行为。
  static nativeapi.Size get desktopMinSize => Platform.isLinux
      ? const nativeapi.Size(width: 0, height: 0)
      : const nativeapi.Size(width: 400, height: 720);
}
