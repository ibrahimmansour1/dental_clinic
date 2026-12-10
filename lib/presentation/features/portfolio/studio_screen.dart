import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/logic/studio_layout.dart';
import '../../providers/providers.dart';
import '../../shell/app_page.dart';
import '../../widgets/photos.dart';
import '../../widgets/ui.dart';
import 'studio_export.dart';

const _bgColors = [Color(0xFFFFFFFF), Color(0xFF111111), Color(0xFFEFE9DD)];
const _logoScales = [.14, .2, .28];

/// Small studio: pick photos (from cases or the device), arrange them, put the logo on top,
/// then save the finished picture into the portfolio and/or share it.
class PortfolioStudioScreen extends ConsumerStatefulWidget {
  const PortfolioStudioScreen({super.key});
  @override
  ConsumerState<PortfolioStudioScreen> createState() => _StudioState();
}

class _StudioState extends ConsumerState<PortfolioStudioScreen> {
  final List<Uint8List> _photos = [];
  final _title = TextEditingController();
  StudioAspect _aspect = StudioAspect.square;
  StudioLayout? _layout; // null = automatic
  bool _labels = true, _logoOn = true, _busy = false;
  int _bg = 0, _corner = 3, _size = 1;

  static const _maxPhotos = 4;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  StudioLayout get _effective {
    final ok = layoutsFor(_photos.length);
    return _layout != null && ok.contains(_layout) ? _layout! : defaultLayout(_photos.length, _aspect);
  }

  Future<void> _fromCases() async {
    final ids = await showAppSheet<List<String>>(context, (_) => const _CasePhotoPicker());
    if (ids == null || ids.isEmpty) return;
    final repo = ref.read(repositoryProvider);
    final out = <Uint8List>[];
    for (final id in ids.take(_maxPhotos - _photos.length)) {
      try {
        out.add(await repo.mediaFile(id).readAsBytes());
      } catch (_) {}
    }
    if (mounted) setState(() => _photos.addAll(out));
  }

  Future<void> _fromDevice() async {
    final room = _maxPhotos - _photos.length;
    if (room <= 0) return;
    final imgs = await pickImages(context, ref);
    if (imgs.isNotEmpty && mounted) setState(() => _photos.addAll(imgs.take(room)));
  }

  /// Draws the finished picture (same layout maths as the preview, independent of what is on screen).
  Future<Uint8List?> _render() async {
    final l = ref.read(l10nProvider);
    final pf = ref.read(dataProvider).portfolio;
    Uint8List? logo;
    if (_logoOn && pf.logo.isNotEmpty) {
      try {
        logo = await ref.read(repositoryProvider).mediaFile(pf.logo).readAsBytes();
      } catch (_) {}
    }
    try {
      return await renderStudioPng(
        photos: _photos,
        layout: _effective,
        aspect: _aspect,
        background: _bgColors[_bg],
        labels: _labels,
        beforeLabel: l.t('قبل'),
        afterLabel: l.t('بعد'),
        logo: logo,
        logoCorner: _corner,
        logoScale: _logoScales[_size],
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _save() async {
    final l = ref.read(l10nProvider);
    if (_photos.isEmpty) return toast(context, l.t('اختار صورة واحدة على الأقل.'));
    setState(() => _busy = true);
    try {
      final png = await _render();
      if (png == null) {
        if (mounted) toast(context, l.t('مقدرناش نعمل الصورة، جرّب تاني.'));
        return;
      }
      await ref.read(clinicProvider.notifier).addOutsideWork(title: _title.text.trim(), photos: [png]);
      if (!mounted) return;
      toast(context, l.t('اتحفظت الصورة في البورتفوليو.'));
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    final l = ref.read(l10nProvider);
    if (_photos.isEmpty) return toast(context, l.t('اختار صورة واحدة على الأقل.'));
    setState(() => _busy = true);
    try {
      final png = await _render();
      if (png == null) {
        if (mounted) toast(context, l.t('مقدرناش نعمل الصورة، جرّب تاني.'));
        return;
      }
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/portfolio-${DateTime.now().millisecondsSinceEpoch}.png');
      await f.writeAsBytes(png);
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
    } catch (_) {
      if (mounted) toast(context, l.t('مقدرناش نشارك الصورة.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _move(int i, int d) {
    final j = i + d;
    if (j < 0 || j >= _photos.length) return;
    setState(() {
      final t = _photos[i];
      _photos[i] = _photos[j];
      _photos[j] = t;
    });
  }

  String _layoutName(L10n l, StudioLayout x) => switch (x) {
        StudioLayout.single => l.t('صورة واحدة'),
        StudioLayout.side => l.t('جنب بعض'),
        StudioLayout.stack => l.t('فوق بعض'),
        StudioLayout.bigPlus => l.t('واحدة كبيرة'),
        StudioLayout.grid => l.t('شبكة'),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final pf = ref.watch(dataProvider).portfolio;
    final ctl = ref.read(clinicProvider.notifier);
    final n = _photos.length;

    return AppPage(title: l.t('استوديو الصور'), children: [
      AppCard(title: l.t('الصور'), children: [
        Hint(l.t('اختار لحد 4 صور (مثلًا قبل وبعد). الترتيب هنا هو ترتيبها في الصورة.')),
        if (n > 0)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < n; i++)
              Col(gap: 4, children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(_photos[i], width: 74, height: 74, fit: BoxFit.cover, cacheWidth: 240)),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  _mini(Icons.chevron_left, i > 0 ? () => _move(i, -1) : null),
                  _mini(Icons.close, () => setState(() => _photos.removeAt(i)), color: c.danger),
                  _mini(Icons.chevron_right, i < n - 1 ? () => _move(i, 1) : null),
                ]),
              ]),
          ]),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Btn(l.t('من صور الحالات'), small: true, icon: const Icon(Icons.collections_outlined), onTap: n < _maxPhotos ? _fromCases : null),
          Btn(l.t('من الموبايل'), small: true, icon: const Icon(Icons.add_photo_alternate_outlined), onTap: n < _maxPhotos ? _fromDevice : null),
        ]),
      ]),
      if (n > 0) ...[
        // live preview = exactly what gets exported
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: DecoratedBox(
              decoration: BoxDecoration(boxShadow: appShadow(c)),
              child: StudioCanvas(
                  photos: _photos,
                  layout: _effective,
                  aspect: _aspect,
                  background: _bgColors[_bg],
                  labels: _labels && n == 2,
                  beforeLabel: l.t('قبل'),
                  afterLabel: l.t('بعد'),
                  logoId: _logoOn ? pf.logo : '',
                  logoCorner: _corner,
                  logoScale: _logoScales[_size],
              ),
            ),
          ),
        ),
        AppCard(title: l.t('الشكل'), children: [
          Field(l.t('المقاس'),
              child: ChipWrap(children: [
                for (final a in StudioAspect.values)
                  AppChip(switch (a) {
                    StudioAspect.square => '1:1',
                    StudioAspect.portrait => '4:5',
                    StudioAspect.story => '9:16',
                  }, on: _aspect == a, onTap: () => setState(() => _aspect = a)),
              ])),
          if (layoutsFor(n).length > 1)
            Field(l.t('الترتيب'),
                child: ChipWrap(children: [
                  for (final x in layoutsFor(n)) AppChip(_layoutName(l, x), on: _effective == x, onTap: () => setState(() => _layout = x)),
                ])),
          Field(l.t('الخلفية'),
              child: ChipWrap(children: [
                for (var i = 0; i < _bgColors.length; i++)
                  AppChip(l.t(['أبيض', 'أسود', 'بيج'][i]), on: _bg == i, onTap: () => setState(() => _bg = i)),
              ])),
          if (n == 2) ChipWrap(children: [AppChip(l.t('كلمتين قبل / بعد'), on: _labels, onTap: () => setState(() => _labels = !_labels))]),
        ]),
        AppCard(title: l.t('اللوجو'), children: [
          if (pf.logo.isEmpty)
            Btn(l.t('اختار اللوجو'), small: true, icon: const Icon(Icons.image_outlined), onTap: () async {
              final imgs = await pickImages(context, ref, multiple: false);
              if (imgs.isNotEmpty) await ctl.setPortfolioLogo(imgs.first);
            })
          else ...[
            ChipWrap(children: [AppChip(l.t('اظهر اللوجو'), on: _logoOn, onTap: () => setState(() => _logoOn = !_logoOn))]),
            if (_logoOn) ...[
              Field(l.t('مكانه'),
                  child: ChipWrap(children: [
                    for (var i = 0; i < 4; i++)
                      AppChip(l.t(['فوق شمال', 'فوق يمين', 'تحت شمال', 'تحت يمين'][i]), on: _corner == i, onTap: () => setState(() => _corner = i)),
                  ])),
              Field(l.t('حجمه'),
                  child: ChipWrap(children: [
                    for (var i = 0; i < 3; i++)
                      AppChip(l.t(['صغير', 'وسط', 'كبير'][i]), on: _size == i, onTap: () => setState(() => _size = i)),
                  ])),
            ],
          ],
        ]),
        AppCard(children: [
          Field(l.t('العنوان (اختياري)'), child: AppInput(controller: _title, hint: l.t('مثال: تبييض الأسنان'))),
          ActionsRow(children: [
            Btn(l.t('حفظ في البورتفوليو'), kind: BtnKind.primary, onTap: _busy ? null : _save),
            Btn(l.t('مشاركة / نشر'), icon: const Icon(Icons.ios_share), onTap: _busy ? null : _share),
          ]),
        ]),
      ],
    ]);
  }

  Widget _mini(IconData icon, VoidCallback? onTap, {Color? color}) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(padding: const EdgeInsets.all(2), child: Icon(icon, size: 20, color: onTap == null ? context.c.line : (color ?? context.c.ink))),
      );
}

/// The picture itself. Drawn in canvas units so the preview and the exported PNG are identical.
class StudioCanvas extends ConsumerWidget {
  const StudioCanvas({
    super.key,
    required this.photos,
    required this.layout,
    required this.aspect,
    required this.background,
    required this.labels,
    required this.beforeLabel,
    required this.afterLabel,
    required this.logoId,
    required this.logoCorner,
    required this.logoScale,
  });
  final List<Uint8List> photos;
  final StudioLayout layout;
  final StudioAspect aspect;
  final Color background;
  final bool labels;
  final String beforeLabel, afterLabel;
  final String logoId;
  final int logoCorner; // 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right
  final double logoScale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rects = studioRects(layout, photos.length, aspect);
    return AspectRatio(
      aspectRatio: aspect.ratio,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final margin = w * .03;
        final lw = w * logoScale;
        return Container(
          color: background,
          child: Stack(children: [
            for (var i = 0; i < photos.length && i < rects.length; i++)
              Positioned(
                left: rects[i].l * w,
                top: rects[i].t * h,
                width: rects[i].w * w,
                height: rects[i].h * h,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(w * .008),
                  child: Stack(fit: StackFit.expand, children: [
                    Image.memory(photos[i], fit: BoxFit.cover, gaplessPlayback: true),
                    if (labels && photos.length == 2)
                      Positioned(
                        left: w * .015,
                        top: w * .015,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: w * .02, vertical: w * .008),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .55), borderRadius: BorderRadius.circular(w)),
                          child: Text(i == 0 ? beforeLabel : afterLabel,
                              style: TextStyle(color: Colors.white, fontSize: w * .035, fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ]),
                ),
              ),
            if (logoId.isNotEmpty)
              Positioned(
                left: logoCorner.isEven ? margin : null,
                right: logoCorner.isEven ? null : margin,
                top: logoCorner < 2 ? margin : null,
                bottom: logoCorner < 2 ? null : margin,
                width: lw,
                child: Image.file(ref.read(repositoryProvider).mediaFile(logoId), fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox()),
              ),
          ]),
        );
      }),
    );
  }
}

/// Pick photos from the registered cases (final results, X-rays and before/after photos).
class _CasePhotoPicker extends ConsumerStatefulWidget {
  const _CasePhotoPicker();
  @override
  ConsumerState<_CasePhotoPicker> createState() => _CasePhotoPickerState();
}

class _CasePhotoPickerState extends ConsumerState<_CasePhotoPicker> {
  final List<String> _sel = [];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final groups = [
      for (final x in d.cases)
        if ([...x.finals, ...x.photos].isNotEmpty) (x, [...x.finals, ...x.photos]),
    ];
    return Col(gap: 12, children: [
      SheetTitle(l.t('صور الحالات')),
      if (groups.isEmpty) EmptyBox(l.t('مفيش صور في الحالات لسه.')),
      for (final (x, ps) in groups)
        Col(gap: 6, children: [
          Text('${l.typeLabel(x.type)}${x.teeth.isNotEmpty ? ' · ${l.teethText(x.teeth)}' : ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final p in ps)
              GestureDetector(
                onTap: () => setState(() => _sel.contains(p.id) ? _sel.remove(p.id) : _sel.add(p.id)),
                child: Stack(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 70, height: 70, child: MediaImage(p.id))),
                  if (_sel.contains(p.id))
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                            color: c.accent.withValues(alpha: .35), borderRadius: BorderRadius.circular(8), border: Border.all(color: c.accent, width: 2)),
                        alignment: Alignment.center,
                        child: Text('${_sel.indexOf(p.id) + 1}', style: TextStyle(color: c.accentInk, fontWeight: FontWeight.w800, fontSize: 18)),
                      ),
                    ),
                ]),
              ),
          ]),
        ]),
      ActionsRow(children: [
        Btn('${l.t('تم')} (${_sel.length})', kind: BtnKind.primary, onTap: () => Navigator.pop(context, _sel)),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
    ]);
  }
}
