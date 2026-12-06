import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../features/cases_log/cases_log_screen.dart';
import '../features/patients/patients_screen.dart';
import '../features/portfolio/portfolio_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/stats/stats_screen.dart';
import '../features/today/today_screen.dart';
import '../providers/providers.dart';
import 'nav.dart';

class _Tab {
  final String id, labelKey;
  final IconData icon;
  final WidgetBuilder root;
  const _Tab(this.id, this.labelKey, this.icon, this.root);
}

final _allTabs = <String, _Tab>{
  'today': _Tab('today', 'اليوم', Icons.wb_sunny_outlined, (_) => const TodayScreen()),
  'patients': _Tab('patients', 'المرضى', Icons.people_alt_outlined, (_) => const PatientsScreen()),
  'log': _Tab('log', 'الحالات', Icons.assignment_outlined, (_) => const CasesLogScreen()),
  'portfolio': _Tab('portfolio', 'البورتفوليو', Icons.photo_outlined, (_) => const PortfolioScreen()),
  'stats': _Tab('stats', 'الإحصائيات', Icons.bar_chart_rounded, (_) => const StatsScreen()),
  'settings': _Tab('settings', 'الإعدادات', Icons.settings_outlined, (_) => const SettingsScreen()),
};

/// Bottom tab bar (tabs can be hidden by admin) with one Navigator per tab.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _keys = <String, GlobalKey<NavigatorState>>{};
  String? _current;

  GlobalKey<NavigatorState> _key(String id) => _keys.putIfAbsent(id, () => GlobalKey<NavigatorState>());

  List<String> _visible() {
    final d = ref.watch(dataProvider);
    return [
      if (d.feature('today')) 'today',
      'patients',
      if (d.feature('log')) 'log',
      if (d.feature('portfolio')) 'portfolio',
      if (d.statsOn) 'stats',
      'settings',
    ];
  }

  void _select(String id) {
    if (_current == id) {
      _key(id).currentState?.popUntil((r) => r.isFirst);
    } else {
      _key(id).currentState?.popUntil((r) => r.isFirst);
      setState(() => _current = id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final tabs = _visible();
    if (_current == null || !tabs.contains(_current)) {
      _current = _current == null ? tabs.first : 'settings';
    }
    final idx = tabs.indexOf(_current!);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (did) return;
        final nav = _key(_current!).currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: c.bg,
        body: Stack(children: [
          IndexedStack(
            index: idx,
            children: [
              for (final id in tabs)
                HeroControllerScope.none(
                  child: Navigator(
                    key: _key(id),
                    onGenerateRoute: (_) => pageRoute(Builder(builder: _allTabs[id]!.root), name: 'root:$id'),
                  ),
                ),
            ],
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 10 + MediaQuery.of(context).padding.bottom,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: c.surface.withValues(alpha: .92),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: c.luxe ? mix(c.accent, c.line, 30) : c.line),
                      ),
                      child: Row(children: [
                        for (final id in tabs)
                          Expanded(
                            child: _TabButton(
                              icon: _allTabs[id]!.icon,
                              label: l.t(_allTabs[id]!.labelKey),
                              on: id == _current,
                              small: tabs.length > 4,
                              onTap: () => _select(id),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.icon, required this.label, required this.on, required this.small, required this.onTap});
  final IconData icon;
  final String label;
  final bool on, small;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = on ? c.accent : c.muted;
    return Semantics(
      selected: on,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(2, 7, 2, 6),
          decoration: BoxDecoration(color: on ? c.accentSoft : null, borderRadius: BorderRadius.circular(20)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 22, color: fg),
            const SizedBox(height: 1),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: small ? 10.5 : 11.5, color: fg, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}
