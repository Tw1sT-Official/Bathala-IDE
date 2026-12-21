import 'package:flutter/services.dart';
import '../models/project_models.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.twist.bathala_ide/native');

  static Future<BuildOutput> buildApk({
    required String projectDir,
    required String appName,
    required String packageName,
  }) async {
    final result = await _channel.invokeMethod<Map<dynamic, dynamic>>('buildApk', {
      'projectDir': projectDir,
      'appName': appName,
      'packageName': packageName,
    });
    if (result == null) {
      throw Exception('Build returned empty result');
    }
    return BuildOutput.fromMap(result);
  }

  static Future<String> installApk(String apkPath) async {
    final res = await _channel.invokeMethod<String>('installApk', {
      'apkPath': apkPath,
    });
    return res ?? 'OK';
  }

  static Future<void> shareApk(String apkPath, {String title = 'Share Built APK'}) async {
    await _channel.invokeMethod('shareApk', {
      'apkPath': apkPath,
      'title': title,
    });
  }

  static Future<void> shareSelfApk() async {
    await _channel.invokeMethod('shareSelfApk');
  }

  static Future<Map<String, dynamic>> getPermissionsStatus() async {
    final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getPermissionsStatus');
    return {
      'canInstallPackages': res?['canInstallPackages'] == true,
      'hasStorageAccess': res?['hasStorageAccess'] == true,
      'sdkInt': (res?['sdkInt'] as num?)?.toInt() ?? 0,
    };
  }

  static Future<void> requestInstallPermission() async {
    await _channel.invokeMethod('requestInstallPermission');
  }

  static Future<void> requestStoragePermission() async {
    await _channel.invokeMethod('requestStoragePermission');
  }

  static Future<void> openAppSettings() async {
    await _channel.invokeMethod('openAppSettings');
  }
}
