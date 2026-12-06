import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/clinical.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../../widgets/ui.dart';

/// "new item" input + Add button.
class AddRow extends StatefulWidget {
  const AddRow({super.key, required this.hint, required this.onAdd, this.number = false});
  final String hint;
  final bool number;

  /// Returns true when the value was accepted (the input is then cleared).
  final Future<bool> Function(String v) onAdd;
  @override
  State<AddRow> createState() => _AddRowState();
}

class _AddRowState extends State<AddRow> {
  final _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final v = _ctl.text.trim();
    if (v.isEmpty) return;
    if (await widget.onAdd(v)) _ctl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, _) {
      final l = ref.watch(l10nProvider);
      return Row(children: [
        Expanded(
          child: AppInput(
            controller: _ctl,
            hint: widget.hint,
            number: widget.number,
            dense: true,
            onSubmitted: (_) => _go(),
          ),
        ),
        const SizedBox(width: 8),
        Btn(l.t('إضافة'), small: true, kind: BtnKind.primary, onTap: _go),
      ]);
    });
  }
}

/// Simple list: text + × (settings: clinics, assistants, custom types).
class SimpleListEditor extends ConsumerWidget {
  const SimpleListEditor({super.key, required this.items, required this.onDelete, required this.addHint, required this.onAdd});
  final List<String> items;
  final void Function(int i) onDelete;
  final String addHint;
  final Future<bool> Function(String v) onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    return Col(gap: 8, children: [
      for (var i = 0; i < items.length; i++)
        Container(
          padding: const EdgeInsetsDirectional.only(start: 12),
          decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line)),
          child: Row(children: [
            Expanded(child: Text(items[i], style: const TextStyle(fontWeight: FontWeight.w500))),
            IconButton(
              tooltip: l.deleteX(items[i]),
              onPressed: () => onDelete(i),
              icon: Icon(Icons.close, size: 18, color: c.danger),
            ),
          ]),
        ),
      AddRow(hint: addHint, onAdd: onAdd),
    ]);
  }
}

/// Admin list editor: every option renamable in place (propagates to saved records),
/// deletable with confirmation, locked items shown as fixed, "restore defaults".
class AdminListCard extends ConsumerWidget {
  const AdminListCard({super.key, required this.listKey, required this.title});
  final String listKey, title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final ctl = ref.read(clinicProvider.notifier);
    final items = d.list(listKey);
    final locked = kLockedListItems[listKey] ?? const [];
    final isNum = listKey == ListKeys.mins;
    final canReset = ListKeys.editable.contains(listKey) && d.settings.lists.containsKey(listKey);
    return AppCard(
      title: l.t(title),
      action: canReset ? Btn(l.t('رجّع الافتراضي'), small: true, onTap: () => ctl.resetList(listKey)) : null,
      children: [
        for (var i = 0; i < items.length; i++)
          _RenameRow(
            key: ValueKey('$listKey-$i-${items[i]}'),
            value: items[i],
            locked: locked.contains(items[i]),
            number: isNum,
            onRename: (v) async {
              final ok = await ctl.renameListItem(listKey, i, v);
              return ok;
            },
            onDelete: () async {
              final ok = await confirmSheet(
                  context, ref, l.deleteOption(items[i]), l.t('احذف'));
              if (ok) await ctl.removeListItem(listKey, i);
            },
          ),
        AddRow(
          hint: l.t('إضافة اختيار جديد'),
          number: isNum,
          onAdd: (v) async {
            if (isNum && (int.tryParse(v) ?? 0) <= 0) return false;
            final ok = await ctl.addListItem(listKey, isNum ? '${int.parse(v)}' : v);
            if (!ok && context.mounted) toast(context, l.t('الاختيار ده موجود بالفعل.'));
            return ok;
          },
        ),
      ],
    );
  }
}

class _RenameRow extends ConsumerStatefulWidget {
  const _RenameRow({super.key, required this.value, required this.locked, required this.number, required this.onRename, required this.onDelete});
  final String value;
  final bool locked, number;
  final Future<bool> Function(String v) onRename;
  final VoidCallback onDelete;
  @override
  ConsumerState<_RenameRow> createState() => _RenameRowState();
}

class _RenameRowState extends ConsumerState<_RenameRow> {
  late final _ctl = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _commit() async {
    var v = _ctl.text.trim();
    if (widget.number) v = int.tryParse(v)?.toString() ?? '';
    if (v == widget.value) return;
    final ok = v.isNotEmpty && await widget.onRename(v);
    if (!ok && mounted) _ctl.text = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    return Row(children: [
      Expanded(
        child: AppInput(
          controller: _ctl,
          focusNode: _focus,
          number: widget.number,
          dense: true,
          enabled: !widget.locked,
          onSubmitted: (_) => _focus.unfocus(),
        ),
      ),
      const SizedBox(width: 6),
      if (widget.locked)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(l.t('ثابت'), style: TextStyle(fontSize: 12, color: c.muted, fontWeight: FontWeight.w600)),
        )
      else
        IconButton(
          tooltip: l.deleteX(widget.value),
          onPressed: widget.onDelete,
          icon: Icon(Icons.close, size: 18, color: c.danger),
        ),
    ]);
  }
}
