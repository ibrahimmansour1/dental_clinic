import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../providers/providers.dart';
import '../widgets/photos.dart';
import '../widgets/ui.dart';

/// Max photos on one outside item.
const kMaxOutsidePhotos = 4;

/// Add outside work to the portfolio: a title, a caption and 1-4 photos. No patient or case needed.
Future<void> showOutsideWorkSheet(BuildContext context) => showAppSheet(context, (_) => const _OutsideSheet());

class _OutsideSheet extends ConsumerStatefulWidget {
  const _OutsideSheet();
  @override
  ConsumerState<_OutsideSheet> createState() => _OutsideSheetState();
}

class _OutsideSheetState extends ConsumerState<_OutsideSheet> {
  final _title = TextEditingController(), _caption = TextEditingController();
  final List<Uint8List> _photos = [];

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final room = kMaxOutsidePhotos - _photos.length;
    if (room <= 0) return;
    final imgs = await pickImages(context, ref);
    if (imgs.isEmpty) return;
    setState(() => _photos.addAll(imgs.take(room)));
  }

  Future<void> _save() async {
    final l = ref.read(l10nProvider);
    if (_photos.isEmpty) return toast(context, l.t('ضيف صورة واحدة على الأقل.'));
    await ref.read(clinicProvider.notifier).addOutsideWork(title: _title.text.trim(), caption: _caption.text.trim(), photos: _photos);
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, l.t('اتضافت للبورتفوليو.'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    return Col(gap: 14, children: [
      SheetTitle(l.t('حالة من بره التطبيق')),
      Hint(l.t('مش لازم مريض ولا حالة مسجلة. ضيف الصور والعنوان وهتظهر في البورتفوليو.')),
      Field(l.t('العنوان'), child: AppInput(controller: _title, hint: l.t('مثال: ابتسامة هوليوود'))),
      Field(l.t('وصف قصير (اختياري)'), child: AppInput(controller: _caption)),
      Field('${l.t('الصور')} (${_photos.length}/$kMaxOutsidePhotos)',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < _photos.length; i++)
              Stack(clipBehavior: Clip.none, children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(_photos[i], width: 76, height: 76, fit: BoxFit.cover, cacheWidth: 240)),
                PositionedDirectional(
                  top: -6,
                  end: -6,
                  child: GestureDetector(
                    onTap: () => setState(() => _photos.removeAt(i)),
                    child: CircleAvatar(radius: 11, backgroundColor: c.danger, child: const Icon(Icons.close, size: 14, color: Colors.white)),
                  ),
                ),
              ]),
            if (_photos.length < kMaxOutsidePhotos)
              GestureDetector(
                onTap: _add,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.lineStrong)),
                  child: Icon(Icons.add_a_photo_outlined, color: c.muted),
                ),
              ),
          ])),
      ActionsRow(children: [
        Btn(l.t('إضافة للبورتفوليو'), kind: BtnKind.primary, onTap: _save),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
    ]);
  }
}
