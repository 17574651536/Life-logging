import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/models/journal_models.dart';
import '../../core/utils/date_formatter.dart';
import 'svg_icon.dart';

/// 安全的单行文本输入弹窗（在 State.dispose 中释放 Controller，避免关闭动画期间报错）
Future<String?> showSingleTextInputDialog(
  BuildContext context, {
  required String title,
  String initialValue = '',
  String hintText = '',
  String? labelText,
  String? prefixText,
  String confirmText = '确定',
  bool showClear = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _SingleTextInputDialog(
      title: title,
      initialValue: initialValue,
      hintText: hintText,
      labelText: labelText,
      prefixText: prefixText,
      confirmText: confirmText,
      showClear: showClear,
    ),
  );
}

class _SingleTextInputDialog extends StatefulWidget {
  const _SingleTextInputDialog({
    required this.title,
    required this.initialValue,
    required this.hintText,
    required this.confirmText,
    required this.showClear,
    this.labelText,
    this.prefixText,
  });

  final String title;
  final String initialValue;
  final String hintText;
  final String? labelText;
  final String? prefixText;
  final String confirmText;
  final bool showClear;

  @override
  State<_SingleTextInputDialog> createState() => _SingleTextInputDialogState();
}

class _SingleTextInputDialogState extends State<_SingleTextInputDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(widget.title, style: AppTextStyles.cardTitle),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => Navigator.pop(context, _ctrl.text.trim()),
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          prefixText: widget.prefixText,
          filled: true,
          fillColor: AppColors.inputSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(context, widget.showClear ? '' : null),
          child: Text(
            widget.showClear ? '清除' : '取消',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: Text(widget.confirmText),
        ),
      ],
    );
  }
}

/// 安全的音乐输入弹窗（返回 (title, artist) 记录；清除时返回 ('', '')；取消返回 null）
Future<(String, String)?> showMusicInputDialog(
  BuildContext context, {
  String initialTitle = '',
  String initialArtist = '',
}) {
  return showDialog<(String, String)>(
    context: context,
    builder: (ctx) => _MusicInputDialog(
      initialTitle: initialTitle,
      initialArtist: initialArtist,
    ),
  );
}

class _MusicInputDialog extends StatefulWidget {
  const _MusicInputDialog({
    required this.initialTitle,
    required this.initialArtist,
  });

  final String initialTitle;
  final String initialArtist;

  @override
  State<_MusicInputDialog> createState() => _MusicInputDialogState();
}

class _MusicInputDialogState extends State<_MusicInputDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _artistCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _artistCtrl = TextEditingController(text: widget.initialArtist);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('记录此刻的音乐', style: AppTextStyles.cardTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleCtrl,
            autofocus: true,
            decoration: InputDecoration(
              labelText: '歌名',
              hintText: '如：夏日微风',
              filled: true,
              fillColor: AppColors.inputSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _artistCtrl,
            decoration: InputDecoration(
              labelText: '歌手（可选）',
              hintText: '如：原声轻音乐',
              filled: true,
              fillColor: AppColors.inputSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, ('', '')),
          child: const Text('清除', style: TextStyle(color: AppColors.textMuted)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.pop(
            context,
            (_titleCtrl.text.trim(), _artistCtrl.text.trim()),
          ),
          child: const Text('保存'),
        ),
      ],
    );
  }
}

/// 安全的个人名片编辑弹窗
Future<(String, String)?> showEditProfileDialog(
  BuildContext context, {
  required String initialNickname,
  required String initialBio,
}) {
  return showDialog<(String, String)>(
    context: context,
    builder: (ctx) => _EditProfileDialog(
      initialNickname: initialNickname,
      initialBio: initialBio,
    ),
  );
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.initialNickname,
    required this.initialBio,
  });

  final String initialNickname;
  final String initialBio;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialNickname);
    _bioCtrl = TextEditingController(text: widget.initialBio);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('编辑个人名片', style: AppTextStyles.cardTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: '昵称',
              filled: true,
              fillColor: AppColors.inputSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bioCtrl,
            decoration: InputDecoration(
              labelText: '个性签名',
              filled: true,
              fillColor: AppColors.inputSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            '取消',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.pop(
            context,
            (_nameCtrl.text.trim(), _bioCtrl.text.trim()),
          ),
          child: const Text('保存'),
        ),
      ],
    );
  }
}

/// 安全的个人备注底部弹窗
Future<void> showQuickNoteSheet(
  BuildContext context, {
  required JournalEntry entry,
  required Future<void> Function(String text) onSubmit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _QuickNoteSheet(entry: entry, onSubmit: onSubmit),
  );
}

class _QuickNoteSheet extends StatefulWidget {
  const _QuickNoteSheet({required this.entry, required this.onSubmit});

  final JournalEntry entry;
  final Future<void> Function(String text) onSubmit;

  @override
  State<_QuickNoteSheet> createState() => _QuickNoteSheetState();
}

class _QuickNoteSheetState extends State<_QuickNoteSheet> {
  final _ctrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(text);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom +
            16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('追加个人备注', style: AppTextStyles.cardTitle),
              IconButton(
                icon: const AppSvgIcon(
                  'close',
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          if (widget.entry.notes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                '还没有追加备注，写下此刻回看的新感受吧～',
                style: AppTextStyles.caption,
              ),
            )
          else
            ...widget.entry.notes.map(
              (note) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(note.content, style: AppTextStyles.body),
                    const SizedBox(height: 4),
                    Text(
                      DateFormatter.relativeStreamTime(note.createdAt),
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: '写一条事后回音...',
                    hintStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13.5,
                    ),
                    filled: true,
                    fillColor: AppColors.inputSurface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                ),
                onPressed: _saving ? null : _submit,
                child: const Text('记录'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
