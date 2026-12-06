import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/common.dart';
import '../../domain/logic/photo_holder.dart';
import '../providers/providers.dart';
import 'ui.dart';

/// Image stored by the MediaStore.
class MediaImage extends ConsumerWidget {
  const MediaImage(this.id, {super.key, this.fit = BoxFit.cover});
  final String id;
  final BoxFit fit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final File f = ref.watch(repositoryProvider).mediaFile(id);
    return Image.file(
      f,
      fit: fit,
      gaplessPlayback: true,
      cacheWidth: fit == BoxFit.contain ? null : 480,
      errorBuilder: (_, _, _) => ColoredBox(color: context.c.surface2, child: Icon(Icons.broken_image_outlined, color: context.c.muted)),
    );
  }
}

/// Ask camera or gallery, then return compressed images.
Future<List<Uint8List>> pickImages(BuildContext context, WidgetRef ref, {bool multiple = true}) async {
  final l = ref.read(l10nProvider);
  final camera = await showAppSheet<bool>(
    context,
    (ctx) => Col(gap: 10, children: [
      SheetTitle(l.t('إضافة صورة')),
      Btn(l.s('الكاميرا', 'Camera'), icon: const Icon(Icons.photo_camera_outlined), onTap: () => Navigator.pop(ctx, true)),
      Btn(l.s('من المعرض', 'From gallery'), icon: const Icon(Icons.photo_library_outlined), onTap: () => Navigator.pop(ctx, false)),
    ]),
  );
  if (camera == null) return [];
  try {
    return await ref.read(imageServiceProvider).pick(camera: camera, multiple: multiple);
  } catch (_) {
    if (context.mounted) toast(context, l.t('الصورة دي مش اتفتحت، جرّب غيرها.'));
    return [];
  }
}

/// Add photos to a holder with the prototype's toasts.
Future<void> addPhotosFlow(BuildContext context, WidgetRef ref, PhotoHolder h, String stage, {int? max}) async {
  final l = ref.read(l10nProvider);
  final imgs = await pickImages(context, ref);
  if (imgs.isEmpty) return;
  final n = await ref.read(clinicProvider.notifier).addPhotos(h, stage, imgs, max: max);
  if (!context.mounted) return;
  if (n == 0 && max != null) {
    toast(context, l.t('أقصى حاجة صورتين ختاميتين.'));
    return;
  }
  toast(context, l.savedPhotos(n, ref.read(syncProvider).online));
}

class PhotoTile extends StatelessWidget {
  const PhotoTile({super.key, required this.photo, required this.index, this.caption, required this.onTap});
  final PhotoRef photo;
  final int index;
  final String? caption;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(color: c.surface2, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(12)),
          child: Stack(fit: StackFit.expand, children: [
            MediaImage(photo.id),
            PositionedDirectional(
              top: 5,
              start: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: .6), borderRadius: BorderRadius.circular(10)),
                child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontSize: 11)),
              ),
            ),
            if (caption != null && caption!.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: Colors.black.withValues(alpha: .62),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(caption!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class AddPhotoTile extends StatelessWidget {
  const AddPhotoTile({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.surface2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: c.lineStrong)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.photo_camera_outlined, color: c.accent, size: 24),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: c.accent, fontSize: 12)),
          ),
        ]),
      ),
    );
  }
}

/// Square grid of photo tiles + an "add" tile.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.photos,
    required this.onOpen,
    this.onAdd,
    this.addLabel = '',
    this.columns = 3,
    this.captionOf,
  });
  final List<PhotoRef> photos;
  final ValueChanged<PhotoRef> onOpen;
  final VoidCallback? onAdd;
  final String addLabel;
  final int columns;
  final String Function(PhotoRef)? captionOf;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      for (var i = 0; i < photos.length; i++)
        PhotoTile(
            photo: photos[i],
            index: i,
            caption: captionOf != null ? captionOf!(photos[i]) : photos[i].note,
            onTap: () => onOpen(photos[i])),
      if (onAdd != null) AddPhotoTile(label: addLabel, onTap: onAdd!),
    ];
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      padding: EdgeInsets.zero,
      children: tiles,
    );
  }
}

/// Full-screen viewer with note + delete (prototype `#viewer`).
/// Returns `null` (closed), or the action taken.
class PhotoViewer extends ConsumerStatefulWidget {
  const PhotoViewer({super.key, required this.photo, required this.title, required this.onSaveNote, required this.onDelete});
  final PhotoRef photo;
  final String title;
  final ValueChanged<String> onSaveNote;
  final VoidCallback onDelete;

  static Future<void> open(BuildContext context, WidgetRef ref,
      {required PhotoRef photo,
      required String title,
      required ValueChanged<String> onSaveNote,
      required Future<void> Function() onDelete}) async {
    final l = ref.read(l10nProvider);
    final del = await Navigator.of(context, rootNavigator: true).push<bool>(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black.withValues(alpha: .94),
      pageBuilder: (_, _, _) => PhotoViewer(photo: photo, title: title, onSaveNote: onSaveNote, onDelete: () {}),
    ));
    if (del == true && context.mounted) {
      if (await confirmSheet(context, ref, l.t('تحذف الصورة دي؟'), l.t('احذف'))) await onDelete();
    }
  }

  /// Viewer for a photo that belongs to a stored holder.
  static Future<void> openHolder(BuildContext context, WidgetRef ref, PhotoHolder h, PhotoRef photo, String title) => open(
        context,
        ref,
        photo: photo,
        title: title,
        onSaveNote: (n) => ref.read(clinicProvider.notifier).setPhotoNote(h, photo.id, n),
        onDelete: () => ref.read(clinicProvider.notifier).deletePhoto(h, photo.id),
      );

  @override
  ConsumerState<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends ConsumerState<PhotoViewer> {
  late final _note = TextEditingController(text: widget.photo.note);

  void _close() {
    if (_note.text.trim() != widget.photo.note) widget.onSaveNote(_note.text.trim());
    Navigator.pop(context, false);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final btn = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(const Color(0xFF222222)),
      foregroundColor: WidgetStateProperty.all(Colors.white),
      side: WidgetStateProperty.all(const BorderSide(color: Color(0xFF555555))),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _close();
      },
      child: Directionality(
        textDirection: l.dir,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: Text('${widget.title} · ${l.dShort(DateTime.fromMillisecondsSinceEpoch(widget.photo.ts))}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                  OutlinedButton(style: btn, onPressed: () => Navigator.pop(context, true), child: Text(l.t('حذف'))),
                  const SizedBox(width: 8),
                  OutlinedButton(style: btn, onPressed: _close, child: Text(l.t('حفظ وإغلاق'))),
                ]),
                const SizedBox(height: 10),
                Expanded(child: InteractiveViewer(maxScale: 5, child: Center(child: MediaImage(widget.photo.id, fit: BoxFit.contain)))),
                const SizedBox(height: 10),
                TextField(
                  controller: _note,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: l.t('ملاحظة على الصورة (رقم الفايل، القناة...)'),
                    hintStyle: const TextStyle(color: Colors.white54),
                    fillColor: const Color(0xFF1C1C1C),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF444444))),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
