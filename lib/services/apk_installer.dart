import 'package:flutter/services.dart';

/// APK 的包名、版本号与签名比对结果
class ApkInfo {
  const ApkInfo({
    required this.packageName,
    required this.versionCode,
    required this.versionName,
    required this.sameSigner,
  });

  final String packageName;
  final int versionCode;
  final String versionName;
  final bool sameSigner;
}

/// 通过 MethodChannel 调用原生安装能力。
/// 普通应用无法静默安装，只能拉起系统安装器由用户确认。
class ApkInstaller {
  const ApkInstaller();

  static const MethodChannel _channel = MethodChannel('pomodoro/installer');

  Future<ApkInfo?> inspect(String path) async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'inspectApk',
      {'path': path},
    );
    if (result == null) return null;
    return ApkInfo(
      packageName: result['packageName'] as String? ?? '',
      versionCode: (result['versionCode'] as num?)?.toInt() ?? 0,
      versionName: result['versionName'] as String? ?? '',
      sameSigner: result['sameSigner'] as bool? ?? false,
    );
  }

  Future<bool> canInstall() async =>
      await _channel.invokeMethod<bool>('canInstallPackages') ?? false;

  Future<void> openInstallSettings() =>
      _channel.invokeMethod<void>('openInstallSettings');

  Future<void> install(String path) =>
      _channel.invokeMethod<void>('installApk', {'path': path});
}
