import 'package:flutter/services.dart';

/// 提示音与震动。
///
/// 首轮交付不引入第三方音频插件，用系统音 + 触觉反馈代替：
/// - 阶段结束时播放系统提示音并触发一次中等强度震动
/// - 点击交互时播放轻点音与轻微震动
///
/// 后续接 audioplayers 后，把 [playChime] 换成真实三音和弦即可，
/// 调用方无需改动。
class AudioService {
  AudioService._();

  static final AudioService instance = AudioService._();

  bool _soundEnabled = true;
  bool _vibrateEnabled = true;

  void configure({required bool soundOn, required bool vibrateOn}) {
    _soundEnabled = soundOn;
    _vibrateEnabled = vibrateOn;
  }

  /// 阶段结束的提示音
  Future<void> playChime({bool emphasis = true}) async {
    if (_vibrateEnabled) {
      await HapticFeedback.heavyImpact();
    }
    if (!_soundEnabled) return;
    // 连续两次系统音，模拟「叮—咚」的两段感
    await SystemSound.play(SystemSoundType.alert);
    await Future<void>.delayed(const Duration(milliseconds: 160));
    await SystemSound.play(SystemSoundType.alert);
    if (_vibrateEnabled) {
      await HapticFeedback.mediumImpact();
    }
  }

  /// 交互轻点
  Future<void> playTick() async {
    if (_vibrateEnabled) {
      await HapticFeedback.selectionClick();
    }
    if (!_soundEnabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// 仅震动，不发声
  Future<void> vibrateLight() async {
    if (!_vibrateEnabled) return;
    await HapticFeedback.lightImpact();
  }
}
