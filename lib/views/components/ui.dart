import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';

/// Small uppercase label that introduces a section.
class Eyebrow extends StatelessWidget {
  final String text;
  final Color? color;
  const Eyebrow(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: Theme.of(context)
          .textTheme
          .labelSmall!
          .copyWith(color: color ?? Palette.of(context).inkMuted),
    );
  }
}

/// White card with a hairline border. Optional tap target.
class PaperCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  const PaperCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final radius = BorderRadius.circular(AppTheme.radius);
    final card = Material(
      color: color ?? p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor ?? p.hairline, width: AppTheme.stroke(p)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (!p.bold) return card;
    // Sarı theme: a hard, un-blurred shadow offset down and to the right.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 4))],
      ),
      child: card,
    );
  }
}

/// A list row: title, optional subtitle, trailing text and a chevron.
class RowTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? trailing;
  final Widget? leading;
  final VoidCallback? onTap;
  final bool showChevron;

  const RowTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
    this.onTap,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: t.bodySmall),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(trailing!,
                    style: t.bodySmall!.copyWith(color: p.inkMuted)),
              ),
            if (showChevron && onTap != null)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(Icons.chevron_right_rounded,
                    size: 20, color: p.inkFaint),
              ),
          ],
        ),
      ),
    );
  }
}

/// Group of rows inside one bordered card, separated by hairlines.
class RowGroup extends StatelessWidget {
  final List<Widget> children;
  const RowGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(indent: 20, color: p.hairline));
      rows.add(children[i]);
    }
    return PaperCard(
      padding: EdgeInsets.zero,
      child: Column(children: rows),
    );
  }
}

/// Thin progress line used across the app.
class ThinProgress extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;
  const ThinProgress(
      {super.key, required this.value, this.color, this.height = 4});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: height,
          backgroundColor: p.bold ? p.sunken : p.hairline,
          color: color ?? (p.bold ? p.red : p.ink),
        ),
      ),
    );
  }
}

/// Line illustration from assets/images, with a light-ink variant in dark mode.
class Illustration extends StatelessWidget {
  final String name;
  final double size;
  const Illustration(this.name, {super.key, this.size = 200});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      'assets/images/$name${dark ? '_dark' : ''}.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
  }
}

/// Standard page padding.
const pagePadding = EdgeInsets.symmetric(horizontal: 20);
