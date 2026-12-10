import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/logic/medical_alerts.dart';
import '../providers/providers.dart';

/// Shared building blocks that reproduce the prototype's look (cards, chips, pills, tiles...).

const kGap = SizedBox(height: 12, width: 12);
const kGap8 = SizedBox(height: 8, width: 8);

List<BoxShadow> appShadow(AppColors c) => [
      BoxShadow(color: Colors.black.withValues(alpha: c.dark ? .3 : .05), blurRadius: 2, offset: const Offset(0, 1)),
      BoxShadow(
          color: (c.dark ? Colors.black : const Color(0xFF0A1E23)).withValues(alpha: c.dark ? .5 : .14),
          blurRadius: 28,
          spreadRadius: -16,
          offset: const Offset(0, 12)),
    ];

BoxDecoration cardDecoration(AppColors c, {double radius = 18, Color? color}) => BoxDecoration(
      color: color ?? c.surface,
      gradient: c.luxe && color == null
          ? LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [mix(c.accent, c.surface, 6), c.surface])
          : null,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.cardBorder),
      boxShadow: appShadow(c),
    );

class AppCard extends StatelessWidget {
  const AppCard({super.key, this.title, this.action, required this.children, this.topColor, this.gap = 12});
  final String? title;
  final Widget? action;
  final List<Widget> children;
  final Color? topColor;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: cardDecoration(c),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        if (topColor != null) Positioned(left: 0, right: 0, top: 0, height: 5, child: ColoredBox(color: topColor!)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (title != null) ...[
              SecHeader(title: title!, action: action),
              SizedBox(height: gap),
            ],
            ..._spaced(children, gap),
          ]),
        ),
      ]),
    );
  }
}

List<Widget> _spaced(List<Widget> w, double gap) {
  final out = <Widget>[];
  for (final x in w) {
    if (out.isNotEmpty) out.add(SizedBox(height: gap));
    out.add(x);
  }
  return out;
}

class Col extends StatelessWidget {
  const Col({super.key, required this.children, this.gap = 8, this.cross = CrossAxisAlignment.stretch});
  final List<Widget> children;
  final double gap;
  final CrossAxisAlignment cross;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: cross, mainAxisSize: MainAxisSize.min, children: _spaced(children, gap));
}

class SecHeader extends StatelessWidget {
  const SecHeader({super.key, required this.title, this.action, this.size = 16});
  final String title;
  final Widget? action;
  final double size;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(title, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700))),
        if (action != null) action!,
      ]);
}

class Hint extends StatelessWidget {
  const Hint(this.text, {super.key, this.align});
  final String text;
  final TextAlign? align;
  @override
  Widget build(BuildContext context) =>
      Text(text, textAlign: align, style: TextStyle(fontSize: 13, color: context.c.muted, height: 1.5));
}

class Ltr extends StatelessWidget {
  const Ltr(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Text(text, textDirection: TextDirection.ltr, style: style);
}

enum PillKind { neutral, warn, ok, acc }

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.kind = PillKind.neutral});
  final String text;
  final PillKind kind;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg) = switch (kind) {
      PillKind.warn => (c.warnSoft, c.warn),
      PillKind.ok => (c.okSoft, c.ok),
      PillKind.acc => (c.accentSoft, c.accent),
      PillKind.neutral => (c.surface2, c.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

enum TagKind { neutral, neg, pos }

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.kind = TagKind.neutral});
  final String text;
  final TagKind kind;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg, br) = switch (kind) {
      TagKind.neg => (c.dangerSoft, c.danger, c.danger.withValues(alpha: .3)),
      TagKind.pos => (c.okSoft, c.ok, c.ok.withValues(alpha: .3)),
      TagKind.neutral => (c.surface2, c.ink, c.line),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: br)),
      child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

class StageBadge extends StatelessWidget {
  const StageBadge({super.key, required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 3, 11, 3),
      decoration: BoxDecoration(
        color: mix(color, c.surface, 15),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: .4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

class Rail extends StatelessWidget {
  const Rail({super.key, required this.colors});
  final List<Color> colors;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 6,
        child: Row(children: [
          for (var i = 0; i < colors.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(child: DecoratedBox(decoration: BoxDecoration(color: colors[i], borderRadius: BorderRadius.circular(3)))),
          ]
        ]),
      );
}

enum TileKind { plain, rem, good, neg }

class TileData {
  final String label, value;
  final TileKind kind;
  final bool big;
  const TileData(this.label, this.value, {this.kind = TileKind.plain, this.big = false});
}

class Tiles extends StatelessWidget {
  const Tiles(this.tiles, {super.key});
  final List<TileData> tiles;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
              decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(14)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(tiles[i].label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.muted)),
                const SizedBox(height: 2),
                Text(
                  tiles[i].value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: tiles[i].big ? 18 : 15,
                    fontWeight: FontWeight.w700,
                    color: switch (tiles[i].kind) {
                      TileKind.rem => c.warn,
                      TileKind.good => c.ok,
                      TileKind.neg => c.danger,
                      TileKind.plain => c.ink,
                    },
                  ),
                ),
              ]),
            ),
          ),
        ]
      ]),
    );
  }
}

/// Rounded chip (filter / pick / toggle).
class AppChip extends StatelessWidget {
  const AppChip(this.label,
      {super.key, this.on = false, this.onTap, this.add = false, this.mini = false, this.dot, this.suffix});
  final String label;
  final bool on, add, mini;
  final VoidCallback? onTap;
  final Color? dot;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final disabled = onTap == null;
    final fg = on ? c.accentInk : add ? c.accent : mini ? c.muted : c.ink;
    return Opacity(
      opacity: disabled && !on ? .55 : 1,
      child: Material(
        color: on ? c.accent : c.surface,
        shape: StadiumBorder(
            side: BorderSide(color: on ? c.accent : c.lineStrong, style: add ? BorderStyle.solid : BorderStyle.solid)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: mini ? 30 : 38),
            padding: EdgeInsets.symmetric(horizontal: mini ? 11 : 14, vertical: mini ? 3 : 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (dot != null) ...[
                Container(width: 9, height: 9, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(label,
                    style: TextStyle(
                        fontSize: mini ? 12.5 : 14, color: fg, fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
              ),
              if (suffix != null) ...[
                const SizedBox(width: 4),
                Text(suffix!, style: TextStyle(fontSize: 11.5, color: on ? fg : c.muted)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class ChipWrap extends StatelessWidget {
  const ChipWrap({super.key, required this.children, this.scroll = false});
  final List<Widget> children;
  final bool scroll;
  @override
  Widget build(BuildContext context) {
    if (scroll) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 8), children[i]]
        ]),
      );
    }
    return Wrap(spacing: 8, runSpacing: 8, children: children);
  }
}

/// Small segmented control (`.seg`).
class Seg<T> extends StatelessWidget {
  const Seg({super.key, required this.options, required this.value, required this.onChanged});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: BoxDecoration(
          color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.lineStrong)),
      clipBehavior: Clip.antiAlias,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final o in options)
          InkWell(
            onTap: () => onChanged(o.$1),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              alignment: Alignment.center,
              color: o.$1 == value ? c.accent : null,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Text(o.$2,
                  style: TextStyle(
                      fontSize: 14,
                      color: o.$1 == value ? c.accentInk : c.ink,
                      fontWeight: o.$1 == value ? FontWeight.w600 : FontWeight.w400)),
            ),
          ),
      ]),
    );
  }
}

/// Three equal tabs (`.seg3`).
class Seg3<T> extends StatelessWidget {
  const Seg3({super.key, required this.options, required this.value, required this.onChanged});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: c.surface2, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
      child: Row(children: [
        for (final o in options)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(o.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                decoration: BoxDecoration(
                  color: o.$1 == value ? c.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: o.$1 == value ? appShadow(c) : null,
                ),
                child: Text(o.$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        color: o.$1 == value ? c.accent : c.muted,
                        fontWeight: o.$1 == value ? FontWeight.w700 : FontWeight.w500)),
              ),
            ),
          ),
      ]),
    );
  }
}

class EmptyBox extends StatelessWidget {
  const EmptyBox(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return CustomPaint(
      painter: _DashedRRect(c.lineStrong),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(18)),
        child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: c.muted)),
      ),
    );
  }
}

class _DashedRRect extends CustomPainter {
  _DashedRRect(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 5), p);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRect o) => o.color != color;
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.accent, mix(c.accent, Colors.black, 55)]),
      ),
      child: Text(name.isEmpty ? '?' : name.characters.first,
          style: TextStyle(color: c.accentInk, fontWeight: FontWeight.w700, fontSize: size * .41)),
    );
  }
}

/// Labelled form field (`.fld`).
class Field extends StatelessWidget {
  const Field(this.label, {super.key, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(label, style: TextStyle(fontSize: 13, color: context.c.muted, fontWeight: FontWeight.w500)),
        const SizedBox(height: 5),
        child,
      ]);
}

/// Text input with the app look; keeps its own controller in sync with [value].
class AppInput extends StatefulWidget {
  const AppInput({
    super.key,
    this.value = '',
    this.hint,
    this.onChanged,
    this.number = false,
    this.decimal = false,
    this.phone = false,
    this.ltr = false,
    this.maxLines = 1,
    this.minLines,
    this.controller,
    this.autofocus = false,
    this.obscure = false,
    this.maxLength,
    this.onSubmitted,
    this.textAlign,
    this.dense = false,
    this.syncValue = true,
    this.focusNode,
    this.enabled = true,
  });
  final FocusNode? focusNode;
  final bool enabled;
  final String value;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final bool number, decimal, phone, ltr, autofocus, obscure, dense;

  /// false for fields that save on every keystroke: the field owns its text after creation.
  final bool syncValue;
  final int? maxLines, minLines, maxLength;
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;
  final TextAlign? textAlign;

  @override
  State<AppInput> createState() => _AppInputState();
}

class _AppInputState extends State<AppInput> {
  late final TextEditingController _c = widget.controller ?? TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(AppInput old) {
    super.didUpdateWidget(old);
    if (widget.syncValue && widget.controller == null && old.value != widget.value && _c.text != widget.value) _c.text = widget.value;
  }

  @override
  void dispose() {
    if (widget.controller == null) _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        focusNode: widget.focusNode,
        enabled: widget.enabled,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        autofocus: widget.autofocus,
        obscureText: widget.obscure,
        maxLength: widget.maxLength,
        textAlign: widget.textAlign ?? TextAlign.start,
        keyboardType: widget.phone
            ? TextInputType.phone
            : widget.number
                ? TextInputType.numberWithOptions(decimal: widget.decimal)
                : (widget.maxLines ?? 2) > 1
                    ? TextInputType.multiline
                    : TextInputType.text,
        textDirection: widget.ltr ? TextDirection.ltr : null,
        maxLines: widget.obscure ? 1 : widget.maxLines,
        minLines: widget.minLines,
        style: TextStyle(fontSize: widget.dense ? 14 : 16),
        decoration: InputDecoration(
          hintText: widget.hint,
          counterText: '',
          contentPadding: widget.dense ? const EdgeInsets.symmetric(horizontal: 10, vertical: 9) : null,
        ),
      );
}

double? parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

/// Number for an input box: '' for 0, no trailing .0.
String numText(num? v) => v == null || v == 0 ? '' : (v == v.roundToDouble() ? '${v.toInt()}' : '$v');

enum BtnKind { normal, primary, danger, link }

class Btn extends StatelessWidget {
  const Btn(this.label,
      {super.key, this.onTap, this.kind = BtnKind.normal, this.small = false, this.icon, this.color});
  final String label;
  final VoidCallback? onTap;
  final BtnKind kind;
  final bool small;
  final Widget? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final r = BorderRadius.circular(small ? 11 : 14);
    final fg = color ??
        switch (kind) {
          BtnKind.primary => c.accentInk,
          BtnKind.danger || BtnKind.link => c.danger,
          BtnKind.normal => c.ink,
        };
    final border = kind == BtnKind.link
        ? null
        : Border.all(
            color: color != null
                ? color!.withValues(alpha: .45)
                : switch (kind) {
                    BtnKind.primary => c.accent,
                    BtnKind.danger => mix(c.danger, c.surface, 50),
                    _ => c.lineStrong,
                  });
    final child = Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (icon != null) ...[IconTheme(data: IconThemeData(color: fg, size: 17), child: icon!), const SizedBox(width: 6)],
      Flexible(
        child: Text(label,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: small ? 14 : 15)),
      ),
    ]);
    return Opacity(
      opacity: onTap == null ? .5 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: r,
          border: border,
          color: kind == BtnKind.link ? null : (kind == BtnKind.primary ? null : c.surface),
          gradient: kind == BtnKind.primary
              ? LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [mix(c.accent, Colors.white, 88), c.accent])
              : null,
          boxShadow: kind == BtnKind.primary
              ? [BoxShadow(color: c.accent.withValues(alpha: .45), blurRadius: 14, spreadRadius: -8, offset: const Offset(0, 6))]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: r,
            onTap: onTap,
            child: Container(
              constraints: BoxConstraints(minHeight: small ? 36 : 46),
              padding: EdgeInsets.symmetric(horizontal: small ? 12 : 16, vertical: small ? 6 : 10),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Two equal buttons side by side (`.actions`).
class ActionsRow extends StatelessWidget {
  const ActionsRow({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: children[i])]
        ]),
      );
}

class SwitchRow extends StatelessWidget {
  const SwitchRow(this.label, {super.key, required this.value, required this.onChanged, this.hint});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? hint;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label, style: hint != null ? TextStyle(fontSize: 13, color: context.c.muted) : null)),
        Switch(value: value, onChanged: onChanged),
      ]);
}

class QRow extends StatelessWidget {
  const QRow(this.label, this.value, {super.key, this.total = false, this.negative = false});
  final String label, value;
  final bool total, negative;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
          border: Border(
              top: total ? BorderSide(color: c.lineStrong, width: 2) : BorderSide.none,
              bottom: total ? BorderSide.none : BorderSide(color: c.line))),
      child: Row(children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: 14, fontWeight: total ? FontWeight.w700 : null))),
        Text(value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: negative ? c.danger : null)),
      ]),
    );
  }
}

/// Two-column key/value grid (`dl.kv`).
class KvGrid extends StatelessWidget {
  const KvGrid(this.items, {super.key});
  final List<(String, String, bool)> items; // label, value, ltr
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var k = i; k < i + 2; k++)
          Expanded(
            child: k >= items.length
                ? const SizedBox()
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(items[k].$1, style: TextStyle(fontSize: 12, color: c.muted)),
                    Text(items[k].$2,
                        textDirection: items[k].$3 ? TextDirection.ltr : null,
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                  ]),
          ),
      ]));
    }
    return Col(gap: 10, children: rows);
  }
}

/// Progress bar of paid / total.
class MoneyBar extends StatelessWidget {
  const MoneyBar(this.fraction, {super.key});
  final double fraction;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 8,
      decoration: BoxDecoration(
          color: c.surface2, borderRadius: BorderRadius.circular(99), border: Border.all(color: c.line)),
      clipBehavior: Clip.antiAlias,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0, 1),
          child: DecoratedBox(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: LinearGradient(colors: [c.accent, mix(c.accent, Colors.white, 70)]))),
        ),
      ),
    );
  }
}

// ---------------- toast / sheets / confirm ----------------

class Toast {
  static OverlayEntry? _entry;
  static Timer? _t;

  static void show(BuildContext context, String msg) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _t?.cancel();
    _entry?.remove();
    final dir = Directionality.of(context);
    _entry = OverlayEntry(
      builder: (ctx) => Positioned(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 96,
        child: IgnorePointer(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Material(
                color: const Color(0xFF14282C),
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Text(msg,
                      textAlign: TextAlign.center,
                      textDirection: dir,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontFamily: kFont)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
    _t = Timer(const Duration(milliseconds: 3400), () {
      _entry?.remove();
      _entry = null;
    });
  }
}

void toast(BuildContext context, String msg) => Toast.show(context, msg);

/// Bottom sheet with grab handle, keyboard-aware scrolling, same look for every form.
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder, {bool dismissible = true}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    showDragHandle: false,
    constraints: const BoxConstraints(maxWidth: 720),
    barrierColor: const Color(0x8C041013),
    builder: (ctx) => SheetFrame(child: builder(ctx)),
  );
}

class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final c = context.c;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: mq.size.height * .92),
      child: Padding(
        padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(18, 10, 18, 18 + mq.padding.bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Center(
              child: Container(
                  width: 44, height: 4, decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 10),
            child,
          ]),
        ),
      ),
    );
  }
}

class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700));
}

/// Confirm sheet (`confirmSheet`): returns true when the user confirms.
Future<bool> confirmSheet(BuildContext context, WidgetRef ref, String msg, String yes) async {
  final l = ref.read(l10nProvider);
  final r = await showAppSheet<bool>(
    context,
    (ctx) => Col(gap: 14, children: [
      SheetTitle(msg),
      ActionsRow(children: [
        Btn(yes, kind: BtnKind.danger, onTap: () => Navigator.pop(ctx, true)),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(ctx, false)),
      ]),
    ]),
  );
  return r == true;
}

/// Red reminder box for [medicalAlerts] (nothing when the list is empty).
class MedicalAlertBanner extends StatelessWidget {
  const MedicalAlertBanner(this.alerts, this.l, {super.key});
  final List<MedicalAlert> alerts;
  final L10n l;
  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) return const SizedBox.shrink();
    final c = context.c;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.danger.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: BorderDirectional(start: BorderSide(color: c.danger, width: 4)),
      ),
      child: Col(gap: 6, children: [
        Row(children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: c.danger),
          const SizedBox(width: 6),
          Text(l.t('تنبيه طبي'), style: TextStyle(fontWeight: FontWeight.w700, color: c.danger)),
        ]),
        for (final a in alerts)
          Text('${l.med(a.condition)}${a.note.isEmpty ? '' : ' (${a.note})'}: ${l.t(a.advice)}',
              style: const TextStyle(fontSize: 13.5, height: 1.45)),
      ]),
    );
  }
}
