import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/constants/clinical.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/dates.dart';
import '../../domain/entities/clinic_data.dart';
import '../../domain/entities/common.dart';
import '../../domain/logic/finance.dart';
import '../../domain/logic/stages.dart';
import '../../domain/repositories/clinic_repository.dart';

/// Generates real A4 PDFs offline (case report + portfolio).
/// The case report NEVER includes: impression, medical history, costs/profit, patient documents.
class PdfService {
  PdfService(this._repo);
  final ClinicRepository _repo;

  static const _teal = PdfColor.fromInt(0xFF0B7A83);
  static const _tealDark = PdfColor.fromInt(0xFF0B5D64);
  static const _grey = PdfColor.fromInt(0xFF555555);
  static const _line = PdfColor.fromInt(0xFFCFD8D9);
  static const _soft = PdfColor.fromInt(0xFFEEF5F5);

  pw.ThemeData? _theme;

  Future<pw.ThemeData> _fonts() async {
    if (_theme != null) return _theme!;
    final reg = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    return _theme = pw.ThemeData.withFont(base: reg, bold: bold);
  }

  Future<pw.MemoryImage?> _img(String id) async {
    final f = _repo.mediaFile(id);
    if (!await f.exists()) return null;
    return pw.MemoryImage(await f.readAsBytes());
  }

  pw.TextDirection _dir(L10n l) => l.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  pw.Widget _h4(String s) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4, top: 8),
      child: pw.Text(s, style: pw.TextStyle(color: _tealDark, fontWeight: pw.FontWeight.bold, fontSize: 12)));

  Future<pw.Widget> _figure(PhotoRef x, String caption, {double h = 120}) async {
    final im = await _img(x.id);
    return pw.Column(children: [
      pw.Container(
        height: h,
        decoration: pw.BoxDecoration(border: pw.Border.all(color: _line), color: _soft),
        child: im == null ? pw.SizedBox() : pw.Image(im, fit: pw.BoxFit.cover),
      ),
      pw.SizedBox(height: 2),
      pw.Text(caption, style: const pw.TextStyle(fontSize: 8, color: _grey), textAlign: pw.TextAlign.center),
    ]);
  }

  pw.Widget _grid(List<pw.Widget> items, {int cols = 3}) {
    final rows = <pw.Widget>[];
    for (var i = 0; i < items.length; i += cols) {
      final chunk = items.sublist(i, (i + cols).clamp(0, items.length));
      rows.add(pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          for (var k = 0; k < cols; k++) ...[
            if (k > 0) pw.SizedBox(width: 6),
            pw.Expanded(child: k < chunk.length ? chunk[k] : pw.SizedBox()),
          ]
        ]),
      ));
    }
    return pw.Column(children: rows);
  }

  Future<Uint8List> caseReport(ClinicData d, String caseId, L10n l, {required bool anon, required bool money}) async {
    final c = d.caseById(caseId)!;
    final p = d.patient(c.patientId);
    final si = StageInfo.of(c);
    final doc = pw.Document(theme: await _fonts(), title: l.typeLabel(c.type));
    final body = <pw.Widget>[];

    body.add(pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _teal, width: 2))),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(l.typeLabel(c.type), style: pw.TextStyle(fontSize: 18, color: _tealDark, fontWeight: pw.FontWeight.bold)),
          if (c.teeth.isNotEmpty) pw.Text(c.teeth.map(l.toothName).join(l.isAr ? ' ، ' : ', ')),
        ])),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text(c.clinic, style: const pw.TextStyle(fontSize: 10, color: _grey)),
          pw.Text(l.dShort(DateTime.fromMillisecondsSinceEpoch(c.createdAt)),
              style: const pw.TextStyle(fontSize: 10, color: _grey)),
        ]),
      ]),
    ));

    if (p != null) {
      body.add(_h4(l.t('المريض')));
      body.add(pw.Text(anon
          ? '${l.genderLabel(p.gender)} · ${l.years(p.age)}'
          : [p.name, l.years(p.age), l.genderLabel(p.gender), if (p.phone.isNotEmpty) p.phone].join(' · ')));
    }

    final dx = [
      for (final t in c.teeth)
        if ((p?.tooth(t).dx ?? '').isNotEmpty) '${l.toothShort(t)}: ${p!.tooth(t).dx}'
    ];
    if (dx.isNotEmpty) {
      body.add(_h4(l.t('التشخيص')));
      body.addAll(dx.map((e) => pw.Text(e)));
    }

    if (si.steps.isNotEmpty) {
      body.add(_h4(l.t('المراحل')));
      body.add(pw.Wrap(spacing: 4, runSpacing: 4, children: [
        for (final x in si.steps)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: pw.BoxDecoration(
              borderRadius: pw.BorderRadius.circular(9),
              border: pw.Border.all(color: si.done.containsKey(x.id) ? _teal : _line),
              color: si.done.containsKey(x.id) ? _soft : PdfColors.white,
            ),
            child: pw.Text('${si.done.containsKey(x.id) ? '• ' : ''}${l.stepLabel(x)}',
                style: pw.TextStyle(
                    fontSize: 9, color: si.done.containsKey(x.id) ? _tealDark : _grey,
                    fontWeight: si.done.containsKey(x.id) ? pw.FontWeight.bold : pw.FontWeight.normal)),
          )
      ]));
    }

    if (c.type == CaseTypes.rct) {
      final rows = [
        for (final t in c.teeth)
          for (final cn in c.canals[t] ?? const [])
            [l.toothShort(t), l.med(cn.name), cn.length.isEmpty ? '' : '${cn.length} ${l.t('مم')}', l.med(cn.note)]
      ];
      if (rows.isNotEmpty) {
        body.add(_h4(l.t('القنوات')));
        body.add(pw.TableHelper.fromTextArray(
          headers: [l.t('السن'), l.t('القناة'), l.t('الطول'), l.t('ملاحظة')],
          data: rows,
          border: pw.TableBorder.all(color: _line),
          headerDecoration: const pw.BoxDecoration(color: _soft),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 10),
          headerAlignment: l.rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          cellAlignment: l.rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        ));
      }
    }

    final sess = sortedSessions(c);
    if (sess.isNotEmpty) {
      body.add(_h4(l.t('الجلسات')));
      for (var i = 0; i < sess.length; i++) {
        final s = sess[i];
        final dt = parseLocal(s.date);
        body.add(pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 5),
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: pw.BoxDecoration(
              border: pw.Border(
                  left: l.rtl ? pw.BorderSide.none : const pw.BorderSide(color: _teal, width: 3),
                  right: l.rtl ? const pw.BorderSide(color: _teal, width: 3) : pw.BorderSide.none)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(
                '${l.sessionN(i + 1)}  ${dt == null ? '' : l.dShort(dt)}${s.minutes > 0 ? ' · ${l.mins(s.minutes)}' : ''}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            if (s.notes.isNotEmpty) pw.Text(s.notes, style: const pw.TextStyle(fontSize: 10)),
          ]),
        ));
      }
    }

    if (c.events.isNotEmpty) {
      body.add(_h4(l.t('مضاعفات وملاحظات خاصة')));
      for (final e in c.events) {
        final figs = <pw.Widget>[
          for (final x in e.before) await _figure(x, l.t('قبل'), h: 90),
          for (final x in e.after) await _figure(x, l.t('بعد'), h: 90),
        ];
        body.add(pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(
              [l.med(e.type), if (e.canal.isNotEmpty) l.canalX(l.med(e.canal)), if (e.outcome.isNotEmpty) l.med(e.outcome)]
                  .join(' · '),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
          if (e.detail.isNotEmpty) pw.Text(e.detail, style: const pw.TextStyle(fontSize: 10)),
          if (e.handling.isNotEmpty) pw.Text(e.handling, style: const pw.TextStyle(fontSize: 10)),
          if (figs.isNotEmpty) pw.SizedBox(height: 4),
          if (figs.isNotEmpty) _grid(figs),
          pw.SizedBox(height: 4),
        ]));
      }
    }

    if (money) {
      body.add(_h4(l.t('الحساب')));
      body.add(pw.Text(
          '${l.agreedX(l.money(c.total))} · ${l.paidColon(l.money(paidOf(c)))} · ${l.remainingColon(l.money(remainingOf(c)))}'));
    }

    for (final st in [...Stages.xraysFor(c.type), ...Stages.photos]) {
      final list = c.photos.where((x) => x.stage == st).toList();
      if (list.isEmpty) continue;
      body.add(_h4(l.stageLabel(st)));
      body.add(_grid([
        for (final x in list)
          await _figure(x, x.note.isNotEmpty ? x.note : l.dShort(DateTime.fromMillisecondsSinceEpoch(x.ts)))
      ]));
    }
    if (c.photos.isEmpty) {
      body.add(pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(l.t('مفيش صور على الحالة دي لسه.'), style: const pw.TextStyle(color: _grey))));
    }

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      textDirection: _dir(l),
      build: (_) => body,
    ));
    return doc.save();
  }

  Future<Uint8List> portfolio(ClinicData d, L10n l) async {
    final pf = d.portfolio;
    final items = d.portfolioItems.where((x) => x.on).toList();
    final title = pf.title.isNotEmpty ? pf.title : l.t('البورتفوليو');
    final doc = pw.Document(theme: await _fonts(), title: title);

    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      textDirection: _dir(l),
      build: (_) => pw.Center(
        child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
          pw.Text(title,
              style: pw.TextStyle(fontSize: 30, color: _tealDark, fontWeight: pw.FontWeight.bold),
              textAlign: pw.TextAlign.center),
          pw.SizedBox(height: 12),
          pw.Container(width: 80, height: 4, color: _teal),
          pw.SizedBox(height: 12),
          if (pf.doctor.isNotEmpty) pw.Text(pf.doctor, style: const pw.TextStyle(fontSize: 16)),
          pw.SizedBox(height: 6),
          pw.Text('${l.pfCount(items.length)} · ${l.dShort(DateTime.now())}', style: const pw.TextStyle(color: _grey)),
        ]),
      ),
    ));

    final blocks = <pw.Widget>[];
    for (final it in items) {
      if (it.isCustom) {
        final imgs = <pw.MemoryImage>[];
        for (final id in it.images) {
          final im = await _img(id);
          if (im != null) imgs.add(im);
        }
        final rows = <List<pw.MemoryImage>>[for (var i = 0; i < imgs.length; i += 2) imgs.skip(i).take(2).toList()];
        blocks.add(pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 28),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            if (it.title.isNotEmpty) pw.Text(it.title, style: pw.TextStyle(fontSize: 17, color: _tealDark, fontWeight: pw.FontWeight.bold)),
            if (it.caption.isNotEmpty) pw.Text(it.caption, style: const pw.TextStyle(fontSize: 11, color: _grey)),
            pw.SizedBox(height: 8),
            for (final r in rows)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Row(children: [
                  for (var i = 0; i < r.length; i++) ...[
                    if (i > 0) pw.SizedBox(width: 8),
                    pw.Expanded(
                        child: pw.Container(
                            height: imgs.length == 1 ? 300 : 200,
                            decoration: pw.BoxDecoration(border: pw.Border.all(color: _line)),
                            child: pw.Image(r[i], fit: pw.BoxFit.cover))),
                  ],
                  if (r.length == 1 && imgs.length > 1) pw.Expanded(child: pw.SizedBox()),
                ]),
              ),
          ]),
        ));
        continue;
      }
      final c = d.caseById(it.caseId)!;
      final p = d.patient(c.patientId);
      final fin = c.finals.take(kMaxFinalPhotos).toList();
      final imgs = <pw.MemoryImage>[];
      for (final f in fin) {
        final im = await _img(f.id);
        if (im != null) imgs.add(im);
      }
      final last = c.sessions.isEmpty ? null : sortedSessions(c).last.date;
      final date = parseLocal(last) ?? DateTime.fromMillisecondsSinceEpoch(c.createdAt);
      blocks.add(pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 28),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(
              '${l.typeLabel(c.type)}${c.teeth.isNotEmpty ? ' · ${l.teethText(c.teeth)}' : ''}',
              style: pw.TextStyle(fontSize: 17, color: _tealDark, fontWeight: pw.FontWeight.bold)),
          pw.Text(
              [if (c.clinic.isNotEmpty) c.clinic, l.dShort(date), if (!pf.anon && p != null) p.name, if (it.caption.isNotEmpty) it.caption]
                  .join(' · '),
              style: const pw.TextStyle(fontSize: 11, color: _grey)),
          pw.SizedBox(height: 8),
          if (imgs.isEmpty) pw.Text(l.t('مفيش صورة ختامية للحالة دي.'), style: const pw.TextStyle(color: _grey)),
          if (imgs.isNotEmpty)
            pw.Row(children: [
              for (var i = 0; i < imgs.length; i++) ...[
                if (i > 0) pw.SizedBox(width: 8),
                pw.Expanded(
                    child: pw.Container(
                        height: imgs.length == 1 ? 300 : 220,
                        decoration: pw.BoxDecoration(border: pw.Border.all(color: _line)),
                        child: pw.Image(imgs[i], fit: pw.BoxFit.cover))),
              ]
            ]),
        ]),
      ));
    }
    if (blocks.isNotEmpty) {
      doc.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        textDirection: _dir(l),
        build: (_) => blocks,
      ));
    }
    return doc.save();
  }
}
