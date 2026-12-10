import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../providers/providers.dart';

Future<DateTime?> pickDate(BuildContext context, DateTime initial, {bool birth = false}) => showDatePicker(
      context: context,
      useRootNavigator: true,
      initialDate: initial,
      firstDate: birth ? DateTime(1900) : DateTime(1990),
      lastDate: birth ? DateTime.now() : DateTime(2100),
    );

Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final d = await pickDate(context, initial);
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(
      context: context, useRootNavigator: true, initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute));
  if (t == null) return null;
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}

class _Box extends StatelessWidget {
  const _Box({required this.text, required this.onTap, this.icon = Icons.calendar_today_outlined, this.onClear, this.placeholder = false});
  final String text;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final IconData icon;
  final bool placeholder;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: c.lineStrong)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(13, 12, 8, 12),
          child: Row(children: [
            Expanded(
                child: Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, color: placeholder ? c.muted : c.ink))),
            if (onClear != null)
              GestureDetector(onTap: onClear, child: Icon(Icons.close, size: 18, color: c.muted))
            else
              Icon(icon, size: 18, color: c.muted),
          ]),
        ),
      ),
    );
  }
}

/// Date input storing `yyyy-MM-dd`.
class DateField extends ConsumerWidget {
  const DateField({super.key, required this.value, required this.onChanged, this.birth = false});
  final String value;
  final ValueChanged<String> onChanged;

  /// Birth-date mode: goes back to 1900, no future dates, opens near 30 years ago.
  final bool birth;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = parseLocal(value);
    return _Box(
      text: d == null ? '—' : '${l.dShort(d)} ${d.year}',
      placeholder: d == null,
      onTap: () async {
        final now = DateTime.now();
        final r = await pickDate(context, d ?? (birth ? DateTime(now.year - 30, 1, 1) : now), birth: birth);
        if (r != null) onChanged(ymd(r));
      },
    );
  }
}

/// Date+time input storing `yyyy-MM-ddTHH:mm` (empty allowed).
class DateTimeField extends ConsumerWidget {
  const DateTimeField({super.key, required this.value, required this.onChanged, this.clearable = true});
  final String value;
  final ValueChanged<String> onChanged;
  final bool clearable;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = parseLocal(value);
    return _Box(
      icon: Icons.event_outlined,
      text: d == null ? '—' : '${l.dShort(d)} ${d.year} · ${l.time(d)}',
      placeholder: d == null,
      onClear: clearable && d != null ? () => onChanged('') : null,
      onTap: () async {
        final now = DateTime.now();
        final r = await pickDateTime(context, d ?? DateTime(now.year, now.month, now.day + 7, 17));
        if (r != null) onChanged(isoLocal(r));
      },
    );
  }
}
