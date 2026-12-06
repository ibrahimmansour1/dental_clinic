import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../../shell/app_page.dart';
import '../../widgets/ui.dart';

/// Shared PDF preview body: live A4 pages + "save / share" button + hint.
class PdfPreviewBody extends ConsumerWidget {
  const PdfPreviewBody({super.key, required this.makePdf, required this.fileName, required this.saveLabel, this.header, this.hint});
  final Future<Uint8List> Function() makePdf;
  final String fileName, saveLabel;
  final Widget? header;
  final String? hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (header != null) ...[header!, const SizedBox(height: 10)],
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: PdfPreview(
              key: key,
              build: (_) => makePdf(),
              useActions: false,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              pdfFileName: fileName,
              scrollViewDecoration: BoxDecoration(color: c.surface2),
              pdfPreviewPageDecoration: const BoxDecoration(
                  color: Colors.white, boxShadow: [BoxShadow(color: Color(0x24000000), blurRadius: 14, offset: Offset(0, 2))]),
              loadingWidget: const CircularProgressIndicator(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Btn(saveLabel, kind: BtnKind.primary, icon: const Icon(Icons.ios_share), onTap: () async {
          final bytes = await makePdf();
          await Printing.sharePdf(bytes: bytes, filename: fileName);
        }),
        if (hint != null) ...[const SizedBox(height: 6), Hint(hint!)],
      ]),
    );
  }
}

/// Case report. Never includes: impression, medical history, costs/profit, patient documents.
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.caseId});
  final String caseId;
  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  bool _anon = true, _money = false;

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final c = d.caseById(widget.caseId);
    if (c == null) return AppPage(title: l.t('معاينة PDF'), children: [EmptyBox(l.t('الحالة مش موجودة.'))]);
    return AppPage(
      title: l.t('معاينة PDF'),
      body: PdfPreviewBody(
        key: ValueKey(Object.hash(_anon, _money, l.mode, identityHashCode(c))),
        makePdf: () => ref.read(pdfServiceProvider).caseReport(d, c.id, l, anon: _anon, money: _money),
        fileName: 'case-${c.id.substring(0, c.id.length.clamp(0, 8))}.pdf',
        saveLabel: l.t('حفظ كملف PDF'),
        header: ChipWrap(children: [
          AppChip(l.t('إخفاء اسم المريض ورقمه'), on: _anon, onTap: () => setState(() => _anon = !_anon)),
          AppChip(l.t('إظهار المبالغ'), on: _money, onTap: () => setState(() => _money = !_money)),
        ]),
        hint: l.s('انطباعك عن المريض والتاريخ المرضي والتكاليف مش بيتحطوا في التقرير.',
            'Your impression of the patient, the medical history and costs are never included in the report.'),
      ),
    );
  }
}
