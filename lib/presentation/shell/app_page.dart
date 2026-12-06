import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../providers/providers.dart';
import '../widgets/ui.dart';

/// Screen frame: large title bar + sync chip, offline banner, scrolling column of cards.
class AppPage extends ConsumerWidget {
  const AppPage({super.key, required this.title, this.children = const [], this.fab, this.gap = 14, this.body});
  final String title;
  final List<Widget> children;
  final Widget? fab;
  final double gap;

  /// Custom body instead of the scrolling column (e.g. PDF preview).
  final Widget? body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final sync = ref.watch(syncProvider);
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              if (canPop) ...[
                _RoundIcon(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: l.t('رجوع'),
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.2)),
              ),
              const SizedBox(width: 10),
              const SyncChip(),
            ]),
          ),
          if (!sync.online)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: c.warnSoft, borderRadius: BorderRadius.circular(12)),
              child: Text(l.offlineBar(sync.pendingData, sync.pendingMedia),
                  style: TextStyle(color: c.warn, fontSize: 13, fontWeight: FontWeight.w500)),
            ),
          Expanded(
            child: body ?? ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
              children: [
                for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]]
              ],
            ),
          ),
        ]),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton:
          fab == null ? null : Padding(padding: const EdgeInsets.only(bottom: 82), child: fab),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: c.surface,
        shape: CircleBorder(side: BorderSide(color: c.line)),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 18, color: c.ink)),
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  @override
  Widget build(BuildContext context) => _RoundIcon(icon: icon, onTap: onTap, tooltip: tooltip);
}

/// "Synced / Syncing / Offline · n pending". Tap toggles the offline simulation (like the prototype).
class SyncChip extends ConsumerWidget {
  const SyncChip({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final s = ref.watch(syncProvider);
    final (bg, fg, txt) = !s.online
        ? (c.warnSoft, c.warn, '${l.t('أوفلاين')}${s.pending > 0 ? ' · ${l.pendingN(s.pending)}' : ''}')
        : s.pending > 0 || s.syncing
            ? (c.accentSoft, c.accent, l.t('جاري المزامنة'))
            : (c.okSoft, c.ok, l.t('متزامن'));
    return Semantics(
      label: l.t('حالة المزامنة، اضغط لتجربة الأوفلاين'),
      button: true,
      child: GestureDetector(
        onTap: () => toggleOffline(context, ref),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _Pulse(color: fg, active: s.online && (s.pending > 0 || s.syncing)),
            const SizedBox(width: 6),
            Text(txt, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

Future<void> toggleOffline(BuildContext context, WidgetRef ref) async {
  final l = ref.read(l10nProvider);
  final on = !ref.read(syncProvider).offlineSim;
  await ref.read(syncProvider.notifier).setOfflineSim(on);
  if (context.mounted) {
    toast(
        context,
        l.t(on
            ? 'وضع الأوفلاين شغال. كل شغلك بيتحفظ على الموبايل وهيترفع لما النت يرجع.'
            : 'النت رجع. التغييرات بتترفع دلوقتي.'));
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.color, required this.active});
  final Color color;
  final bool active;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  void _sync() {
    if (widget.active && !_a.isAnimating) {
      _a.repeat(reverse: true);
    } else if (!widget.active && _a.isAnimating) {
      _a.stop();
      _a.value = 0;
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: .25).animate(_a),
        child: Container(width: 8, height: 8, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
      );
}
