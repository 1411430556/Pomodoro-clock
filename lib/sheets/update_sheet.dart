import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/changelog_service.dart';
import '../state/update_controller.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import '../widgets/markdown_view.dart';

/// 检查更新弹层。所有状态都由 [UpdateController] 驱动。
class UpdateSheet extends StatefulWidget {
  const UpdateSheet({super.key, required this.update, required this.onToast});

  final UpdateController update;
  final ValueChanged<String> onToast;

  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<UpdateSheet> {
  UpdateController get _update => widget.update;

  /// 当前版本更新内容的展开状态；内容只在第一次点击时从内置 CHANGELOG 读取
  bool _notesExpanded = false;
  bool _notesLoading = false;
  bool _notesLoaded = false;
  String? _notes;

  /// 「已是最新版本」页点重新检查时为 true：保持原布局只在按钮上转圈
  bool _rechecking = false;

  @override
  void initState() {
    super.initState();
    // 每次打开都重新检查；下载、校验、安装阶段会被 check 内部的守卫挡住
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _update.check();
    });
  }

  Future<void> _toggleCurrentNotes() async {
    if (_notesLoading) return;

    var notes = _notes;
    if (!_notesLoaded) {
      setState(() => _notesLoading = true);
      try {
        notes = await loadChangelogSection(_update.currentVersionName);
      } catch (_) {
        notes = null;
      }
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _notesLoaded = true;
        _notesLoading = false;
      });
    }

    if (notes == null) {
      widget.onToast('当前版本暂无更新记录');
      return;
    }
    setState(() => _notesExpanded = !_notesExpanded);
  }

  Future<void> _recheck() async {
    if (_rechecking) return;
    setState(() => _rechecking = true);
    try {
      await _update.check();
    } finally {
      if (mounted) setState(() => _rechecking = false);
    }
    if (!mounted) return;
    switch (_update.phase) {
      case UpdatePhase.available:
        final version = _update.release?.version;
        widget.onToast(version == null ? '发现新版本' : '发现新版本 v$version');
        break;
      case UpdatePhase.upToDate:
        widget.onToast('已是最新版本');
        break;
      case UpdatePhase.error:
        widget.onToast(_update.errorMessage ?? '检查更新失败，请稍后重试');
        break;
      default:
        break;
    }
  }

  void _copyReleasesLink() {
    Clipboard.setData(ClipboardData(text: _update.releasesPage));
    widget.onToast('下载链接已复制');
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletteScope.of(context).palette;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: palette.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _update,
          builder: (context, _) => Column(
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '检查更新',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _update.currentVersionName.isEmpty
                              ? '正在读取当前版本'
                              : '当前版本 v${_update.currentVersionName}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: palette.textFaint,
                          ),
                        ),
                      ],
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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                  child: _buildBody(palette),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(Palette palette) {
    switch (_update.phase) {
      case UpdatePhase.idle:
        return _StatusView(
          palette: palette,
          busy: true,
          title: '正在连接 GitHub',
          message: '马上就好',
        );
      case UpdatePhase.checking:
        // 从「已是最新版本」页点重新检查时保持原布局，只在按钮上转圈，避免整页跳动
        if (_rechecking) return _buildUpToDate(palette);
        return _StatusView(
          palette: palette,
          busy: true,
          title: '正在连接 GitHub',
          message: '马上就好',
        );
      case UpdatePhase.upToDate:
        return _buildUpToDate(palette);
      case UpdatePhase.available:
        return _buildAvailable(palette);
      case UpdatePhase.downloading:
        return _buildDownloading(palette);
      case UpdatePhase.verifying:
        return _StatusView(
          palette: palette,
          busy: true,
          title: '正在校验安装包',
          message: '核对包名、版本号与签名',
        );
      case UpdatePhase.readyToInstall:
        return _buildReady(palette);
      case UpdatePhase.needPermission:
        return _buildPermission(palette);
      case UpdatePhase.installing:
        return _StatusView(
          palette: palette,
          icon: Icons.system_update_rounded,
          title: '已打开系统安装器',
          message: '请在系统弹窗中确认安装',
        );
      case UpdatePhase.error:
        return _buildError(palette);
    }
  }

  Widget _buildUpToDate(Palette palette) {
    final checking = _rechecking && _update.phase == UpdatePhase.checking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusView(
          palette: palette,
          icon: Icons.check_circle_rounded,
          title: '已是最新版本',
          message: '当前 v${_update.currentVersionName}，可以安心专注了',
          actions: [
            _PrimaryAction(
              text: '重新检查',
              palette: palette,
              busy: checking,
              onTap: _recheck,
            ),
            const SizedBox(height: 8),
            _SecondaryAction(
              text: _notesExpanded ? '收起更新内容' : '查看本版更新',
              palette: palette,
              onTap: _toggleCurrentNotes,
            ),
            const SizedBox(height: 8),
            _SecondaryAction(
              text: '知道了',
              palette: palette,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
        if (_notesExpanded && _notes != null) ...[
          const SizedBox(height: 16),
          _NotesPanel(
            palette: palette,
            title: 'v${_update.currentVersionName} 更新内容',
            markdown: _notes!,
            maxHeight: 240,
          ),
        ],
      ],
    );
  }

  Widget _buildAvailable(Palette palette) {
    final release = _update.release;
    final asset = _update.asset;
    if (release == null || asset == null) {
      return _buildError(palette);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
            border: Border.all(color: palette.border, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.a1.withValues(alpha: 0.9),
                      palette.a2.withValues(alpha: 0.9),
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.system_update_rounded,
                  size: 22,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '发现新版本 v${release.version}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_formatSize(asset.size)} · ${_formatDate(release.publishedAt)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: palette.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (release.body.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          _NotesPanel(
            palette: palette,
            title: '更新内容',
            markdown: release.body.trim(),
          ),
        ],
        const SizedBox(height: 16),
        _PrimaryAction(
          text: '下载并安装',
          palette: palette,
          onTap: _update.download,
        ),
        const SizedBox(height: 8),
        _SecondaryAction(
          text: '稍后再说',
          palette: palette,
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }

  Widget _buildDownloading(Palette palette) {
    final percent = (_update.progress * 100).clamp(0, 100).toInt();
    final source = _update.downloadSourceName;
    final received = _update.downloadedBytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '正在下载 v${_update.release?.version ?? ''}',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: palette.text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$percent% · ${source.isEmpty ? '正在选择最优线路' : source}',
          style: TextStyle(fontSize: 11.5, color: palette.textFaint),
        ),
        const SizedBox(height: 4),
        Text(
          received > 0
              ? '${_formatSpeed(_update.downloadSpeed)} · '
                    '${_formatSize(received)} / '
                    '${_formatSize(_update.downloadTotalBytes)}'
              : '正在测速，自动挑选最快的线路',
          style: TextStyle(fontSize: 11.5, color: palette.textFaint),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: _update.progress <= 0 ? null : _update.progress,
            minHeight: 8,
            backgroundColor: palette.track,
            valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '速度过慢会自动切换线路，中断后可从已下载的位置续传',
          style: TextStyle(fontSize: 11, color: palette.textFaint),
        ),
        const SizedBox(height: 18),
        _SecondaryAction(
          text: '后台下载，先关闭',
          palette: palette,
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }

  Widget _buildReady(Palette palette) {
    return _StatusView(
      palette: palette,
      icon: Icons.verified_rounded,
      title: '安装包已就绪',
      message: '签名与版本校验通过。安装会重启应用，当前计时会丢失。',
      actions: [
        _PrimaryAction(text: '立即安装', palette: palette, onTap: _update.install),
        const SizedBox(height: 8),
        _SecondaryAction(
          text: '稍后安装',
          palette: palette,
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }

  Widget _buildPermission(Palette palette) {
    return _StatusView(
      palette: palette,
      icon: Icons.shield_outlined,
      title: '需要允许安装未知应用',
      message: '系统要求手动授权一次，授权后返回此页继续安装。',
      actions: [
        _PrimaryAction(
          text: '去设置授权',
          palette: palette,
          onTap: _update.openInstallSettings,
        ),
        const SizedBox(height: 8),
        _SecondaryAction(
          text: '我已授权，继续安装',
          palette: palette,
          onTap: _update.install,
        ),
      ],
    );
  }

  Widget _buildError(Palette palette) {
    final message = _update.errorMessage ?? '检查更新失败，请稍后重试';
    return _StatusView(
      palette: palette,
      icon: Icons.error_outline_rounded,
      title: '没能完成',
      message: message,
      actions: [
        _PrimaryAction(
          text: _update.release == null ? '重新检查' : '重试',
          palette: palette,
          onTap: () {
            if (_update.hasApk) {
              _update.install();
            } else if (_update.release != null) {
              _update.download();
            } else {
              _update.check();
            }
          },
        ),
        const SizedBox(height: 8),
        _SecondaryAction(
          text: '复制下载链接',
          palette: palette,
          onTap: _copyReleasesLink,
        ),
      ],
    );
  }

  static String _formatSize(int bytes) {
    if (bytes <= 0) return '大小未知';
    final mb = bytes / 1024 / 1024;
    if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  static String _formatSpeed(double bytesPerSecond) {
    if (bytesPerSecond <= 0) return '0 KB/s';
    final kb = bytesPerSecond / 1024;
    if (kb >= 1024) return '${(kb / 1024).toStringAsFixed(1)} MB/s';
    return '${kb.toStringAsFixed(0)} KB/s';
  }

  static String _formatDate(DateTime? time) {
    if (time == null) return '发布时间未知';
    final local = time.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({
    required this.palette,
    required this.title,
    required this.message,
    this.icon,
    this.busy = false,
    this.actions = const [],
  });

  final Palette palette;
  final String title;
  final String message;
  final IconData? icon;
  final bool busy;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: busy
              ? SizedBox(
                  width: 42,
                  height: 42,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                    backgroundColor: palette.track,
                  ),
                )
              : Icon(
                  icon ?? Icons.info_outline_rounded,
                  size: 42,
                  color: palette.accent,
                ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: palette.text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.5,
            color: palette.textFaint,
          ),
        ),
        if (actions.isNotEmpty) ...[const SizedBox(height: 20), ...actions],
      ],
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.text,
    required this.palette,
    required this.onTap,
    this.busy = false,
  });

  final String text;
  final Palette palette;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: busy ? null : onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              palette.a1.withValues(alpha: 0.95),
              palette.a2.withValues(alpha: 0.95),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: palette.accent.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            if (busy) ...[
              const SizedBox(width: 8),
              const SizedBox(
                width: 15,
                height: 15,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({
    required this.text,
    required this.palette,
    required this.onTap,
  });

  final String text;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: palette.textDim,
          ),
        ),
      ),
    );
  }
}

/// 更新内容面板：强调色小标题 + 可滚动的 Markdown 正文
class _NotesPanel extends StatelessWidget {
  const _NotesPanel({
    required this.palette,
    required this.title,
    required this.markdown,
    this.maxHeight = 180,
  });

  final Palette palette;
  final String title;
  final String markdown;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: palette.accent,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          constraints: BoxConstraints(maxHeight: maxHeight),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
            border: Border.all(color: palette.border, width: 1),
          ),
          child: SingleChildScrollView(
            child: MarkdownView(markdown: markdown, palette: palette),
          ),
        ),
      ],
    );
  }
}
