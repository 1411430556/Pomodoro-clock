import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../models/models.dart';
import '../state/settings_controller.dart';
import '../state/update_controller.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import 'update_sheet.dart';

/// 设置面板（底部抽屉）
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.settings,
    required this.update,
    required this.onToast,
  });

  final SettingsController settings;
  final UpdateController update;
  final ValueChanged<String> onToast;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  SettingsController get _s => widget.settings;
  Settings get _v => _s.settings;

  /// 从 APK 的 versionName 读取，随发布版本自动变化。
  /// 读取是异步的，先给个占位，拿到后刷新。
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _appVersion = info.version.isEmpty ? info.buildNumber : info.version;
      });
    } catch (_) {
      // 取不到就留空，不显示版本号也不影响使用
      if (!mounted) return;
      setState(() => _appVersion = '');
    }
  }

  void _patch(Settings next) => _s.patch(next);

  void _openUpdate() {
    widget.update.markSeen();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) =>
          UpdateSheet(update: widget.update, onToast: widget.onToast),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 面板直接读 _s.settings 与更新状态，必须监听两个 controller 才会跟着变
    return ListenableBuilder(
      listenable: Listenable.merge([_s, widget.update]),
      builder: (context, _) => _buildSheet(context),
    );
  }

  Widget _buildSheet(BuildContext context) {
    final palette = PaletteScope.of(context).palette;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: palette.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset > 0 ? 0 : 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 16, 8),
                child: Row(
                  children: [
                    Text(
                      '设置',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: palette.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.border, width: 1),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: palette.textDim,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                  shrinkWrap: true,
                  children: [
                    _SectionLabel('节奏', palette: palette),
                    _NumberRow(
                      title: '长休间隔',
                      hint: '每几个番茄进入长休息',
                      value: _v.longEvery,
                      suffix: '个',
                      min: 2,
                      max: 8,
                      palette: palette,
                      onChanged: (v) => _patch(_v.copyWith(longEvery: v)),
                    ),
                    const SizedBox(height: 12),
                    _SectionLabel('自动化', palette: palette),
                    _ToggleRow(
                      title: '自动开始休息',
                      hint: '专注结束后直接进入休息',
                      value: _v.autoStartBreak,
                      palette: palette,
                      onChanged: (v) => _patch(_v.copyWith(autoStartBreak: v)),
                    ),
                    _ToggleRow(
                      title: '自动开始专注',
                      hint: '休息结束后直接进入专注',
                      value: _v.autoStartFocus,
                      palette: palette,
                      onChanged: (v) => _patch(_v.copyWith(autoStartFocus: v)),
                    ),
                    const SizedBox(height: 12),
                    _SectionLabel('提醒', palette: palette),
                    _ToggleRow(
                      title: '提示音',
                      hint: '阶段结束时播放柔和音效',
                      value: _v.soundOn,
                      palette: palette,
                      onChanged: (v) => _patch(_v.copyWith(soundOn: v)),
                    ),
                    _ToggleRow(
                      title: '震动反馈',
                      hint: '阶段结束与点击时轻微震动',
                      value: _v.vibrateOn,
                      palette: palette,
                      onChanged: (v) => _patch(_v.copyWith(vibrateOn: v)),
                    ),
                    const SizedBox(height: 12),
                    _SectionLabel('主题', palette: palette),
                    _ThemeOption(
                      title: '深色霓虹',
                      hint: '渐变光晕 · 夜间',
                      selected: _v.theme == AppThemeMode.neon,
                      swatch: const [
                        Color(0xFF6D5EFC),
                        Color(0xFF22D3EE),
                        Color(0xFFFF5F9E),
                      ],
                      palette: palette,
                      onTap: () =>
                          _patch(_v.copyWith(theme: AppThemeMode.neon)),
                    ),
                    _ThemeOption(
                      title: '莫兰迪奶油',
                      hint: '柔和低饱和 · 白天',
                      selected: _v.theme == AppThemeMode.morandi,
                      swatch: const [
                        Color(0xFF8D9BB5),
                        Color(0xFFA8B5A2),
                        Color(0xFFC9A0A8),
                      ],
                      palette: palette,
                      onTap: () =>
                          _patch(_v.copyWith(theme: AppThemeMode.morandi)),
                    ),
                    _ThemeOption(
                      title: '樱花粉',
                      hint: '柔和粉调 · 白天',
                      selected: _v.theme == AppThemeMode.sakura,
                      swatch: const [
                        Color(0xFFD98BA6),
                        Color(0xFFB8A6D9),
                        Color(0xFFE8B4C8),
                      ],
                      palette: palette,
                      onTap: () =>
                          _patch(_v.copyWith(theme: AppThemeMode.sakura)),
                    ),
                    const SizedBox(height: 12),
                    _SectionLabel('关于', palette: palette),
                    _ActionRow(
                      title: '检查更新',
                      palette: palette,
                      trailing: widget.update.hasUnseenUpdate
                          ? '发现 v${widget.update.release?.version ?? ''}'
                          : (_appVersion.isEmpty ? null : 'v$_appVersion'),
                      trailingHighlight: widget.update.hasUnseenUpdate,
                      onTap: _openUpdate,
                    ),
                    const SizedBox(height: 12),
                    _SectionLabel('数据', palette: palette),
                    _ActionRow(
                      title: '恢复默认设置',
                      palette: palette,
                      onTap: () {
                        _s.reset();
                        widget.onToast('已恢复默认设置');
                      },
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Text(
                        _appVersion.isEmpty
                            ? '数据保存在本机，不会上传'
                            : '数据保存在本机，不会上传 · 番茄钟 v$_appVersion',
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.textFaint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {required this.palette});

  final String text;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 0, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: palette.textFaint,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _NumberRow extends StatelessWidget {
  const _NumberRow({
    required this.title,
    required this.hint,
    required this.value,
    required this.suffix,
    required this.min,
    required this.max,
    required this.palette,
    required this.onChanged,
  });

  final String title;
  final String hint;
  final int value;
  final String suffix;
  final int min;
  final int max;
  final Palette palette;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hint,
                    style: TextStyle(fontSize: 11.5, color: palette.textFaint),
                  ),
                ],
              ),
            ),
            _Stepper(
              value: value,
              suffix: suffix,
              min: min,
              max: max,
              palette: palette,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.suffix,
    required this.min,
    required this.max,
    required this.palette,
    required this.onChanged,
  });

  final int value;
  final String suffix;
  final int min;
  final int max;
  final Palette palette;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            enabled: value > min,
            palette: palette,
            onTap: () {
              final next = (value - 1).clamp(min, max);
              if (next != value) onChanged(next);
            },
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 54),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  suffix,
                  style: TextStyle(fontSize: 11, color: palette.textFaint),
                ),
              ],
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            enabled: value < max,
            palette: palette,
            onTap: () {
              final next = (value + 1).clamp(min, max);
              if (next != value) onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: SizedBox(
        width: 30,
        height: 30,
        child: Icon(
          icon,
          size: 16,
          color: enabled
              ? palette.textDim
              : palette.textFaint.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.hint,
    required this.value,
    required this.palette,
    required this.onChanged,
  });

  final String title;
  final String hint;
  final bool value;
  final Palette palette;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hint,
                    style: TextStyle(fontSize: 11.5, color: palette.textFaint),
                  ),
                ],
              ),
            ),
            _Switch(value: value, palette: palette, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.value,
    required this.palette,
    required this.onChanged,
  });

  final bool value;
  final Palette palette;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: AppMetrics.springCurve,
        width: 46,
        height: 27,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value
              ? palette.accent.withValues(alpha: 0.9)
              : palette.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: value ? palette.accent : palette.borderStrong,
            width: 1,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 240),
          curve: AppMetrics.springCurve,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 19,
            height: 19,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.title,
    required this.hint,
    required this.selected,
    required this.swatch,
    required this.palette,
    required this.onTap,
  });

  final String title;
  final String hint;
  final bool selected;
  final List<Color> swatch;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMetrics.fast,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: selected ? palette.surface2 : palette.surface,
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          border: Border.all(
            color: selected
                ? palette.accent.withValues(alpha: 0.6)
                : palette.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Row(
              children: [
                for (final color in swatch)
                  Container(
                    width: 18,
                    height: 18,
                    margin: const EdgeInsets.only(right: 5),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  Text(
                    hint,
                    style: TextStyle(fontSize: 11, color: palette.textFaint),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 20, color: palette.accent),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.title,
    required this.palette,
    required this.onTap,
    this.trailing,
    this.trailingHighlight = false,
  });

  final String title;
  final Palette palette;
  final VoidCallback onTap;
  final String? trailing;
  final bool trailingHighlight;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Row(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: palette.textDim,
              ),
            ),
            const Spacer(),
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: trailingHighlight
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: trailingHighlight ? palette.accent : palette.textFaint,
                ),
              ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: palette.textFaint,
            ),
          ],
        ),
      ),
    );
  }
}
