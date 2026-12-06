import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/clinical.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../domain/entities/dental_case.dart';
import '../../domain/entities/patient.dart';
import '../../domain/logic/appointments.dart';
import '../../domain/logic/finance.dart';
import '../../domain/logic/stages.dart';
import '../providers/providers.dart';
import '../shell/nav.dart';
import 'ui.dart';

String stageLabel(L10n l, StageInfo si) => si.labelKey != null ? l.t(si.labelKey!) : l.stepLabel(si.lastStep!);

class CaseStageBadge extends ConsumerWidget {
  const CaseStageBadge(this.si, {super.key});
  final StageInfo si;
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      StageBadge(color: context.c.stage(si.color), label: stageLabel(ref.watch(l10nProvider), si));
}

/// Stage progress rail (optional steps not done are omitted).
class CaseRail extends StatelessWidget {
  const CaseRail(this.si, {super.key});
  final StageInfo si;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (si.n == 0) return Rail(colors: [si.finished ? c.k[7] : c.line]);
    return Rail(colors: [
      for (var i = 0; i < si.n; i++)
        if (!si.steps[i].optional || si.done.containsKey(si.steps[i].id))
          si.done.containsKey(si.steps[i].id) ? c.stepColor(i, si.n) : c.line
    ]);
  }
}

/// "day label + time" short form used in lists.
String dLabelShort(L10n l, DateTime d) {
  final lbl = l.dayLabel(d, dayDiff(d));
  return '${lbl.length > 9 ? l.dShort(d) : lbl} ${l.time(d)}';
}

Widget impressionTags(Patient p, L10n l, {int max = 99}) => Wrap(spacing: 5, runSpacing: 5, children: [
      for (final t in p.impression.tags.take(max))
        Tag(l.t(t), kind: kNegTags.contains(t) ? TagKind.neg : kPosTags.contains(t) ? TagKind.pos : TagKind.neutral),
    ]);

/// Case card with stage-coloured edge (`.lcard`).
class CaseCard extends ConsumerWidget {
  const CaseCard(this.c, {super.key, this.showPatient = false});
  final DentalCase c;
  final bool showPatient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final si = StageInfo.of(c);
    final p = d.patient(c.patientId);
    final na = caseNext(c);
    final rem = remainingOf(c);
    final paid = paidOf(c);
    final color = col.stage(si.color);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openCase(context, c.id, patientId: c.patientId),
        child: Container(
          decoration: cardDecoration(col),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(width: 5, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 14, 14, 14),
                  child: Col(gap: 8, children: [
                    Row(children: [
                      Expanded(
                        child: Text(showPatient ? (p?.name ?? '') : l.typeLabel(c.type),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: CaseStageBadge(si)),
                    ]),
                    Text(
                      [
                        if (showPatient) l.typeLabel(c.type),
                        l.teethText(c.teeth),
                        if (c.clinic.isNotEmpty) c.clinic,
                      ].join(' · '),
                      style: TextStyle(fontSize: 13.5, color: col.muted),
                    ),
                    CaseRail(si),
                    Row(children: [
                      Expanded(child: Text(l.paidOfTotal(l.money(paid), l.money(c.total)), style: const TextStyle(fontSize: 13.5))),
                      rem > 0 ? Pill(l.dueX(l.money(rem)), kind: PillKind.warn) : Pill(l.t('مدفوعة بالكامل'), kind: PillKind.ok),
                    ]),
                    Text(
                      '${l.sessionsN(c.sessions.length)} · ${l.timeMeta(l.mins(minutesOf(c)))}'
                      '${na != null ? ' · ${l.nextX(dLabelShort(l, na))}' : ''}',
                      style: TextStyle(fontSize: 12.5, color: col.muted),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
