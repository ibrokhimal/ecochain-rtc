import 'package:flutter/material.dart';

import 'meet_design.dart';

/// Width of the results column: long lines are hard to read.
const resultsMaxWidth = 880.0;

/// Centres [child] in a readable column with page padding.
class ResultsColumn extends StatelessWidget {
  /// Creates a column.
  const ResultsColumn({super.key, required this.children});

  /// Content, top to bottom.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
    children: [
      for (final child in children)
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: resultsMaxWidth),
            child: child,
          ),
        ),
    ],
  );
}

/// A card for one result: an icon, the text and optional details below.
class ResultCard extends StatelessWidget {
  /// Creates a card.
  const ResultCard({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor,
    this.details = const [],
    this.trailing,
    this.onTap,
  });

  /// Kind of the result.
  final IconData icon;

  /// Colour of [icon]; the accent by default.
  final Color? iconColor;

  /// Main text.
  final String title;

  /// Chips or short facts under [title].
  final List<Widget> details;

  /// Actions at the end.
  final Widget? trailing;

  /// Opens the result.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    final color = iconColor ?? c.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MeetShapes.lg),
          side: BorderSide(color: c.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: details.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(MeetShapes.md),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: details.isEmpty ? 0 : 8),
                        child: SelectableText(title, style: text.body.copyWith(height: 1.4)),
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(spacing: 8, runSpacing: 6, children: details),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small coloured label: a status, a person, a date.
class ResultChip extends StatelessWidget {
  /// Creates a chip.
  const ResultChip({super.key, required this.label, this.icon, this.color});

  /// Text of the chip.
  final String label;

  /// Optional leading icon.
  final IconData? icon;

  /// Tint; neutral when `null`.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final fg = color ?? c.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color == null ? c.surfaceAlt : color!.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(MeetShapes.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 5)],
          Text(
            label,
            style: MeetText(c).caption.copyWith(color: fg, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// What an empty tab would hold.
class ResultsEmpty extends StatelessWidget {
  /// Creates an empty state.
  const ResultsEmpty({super.key, required this.icon, required this.title, this.hint});

  /// Kind of the missing results.
  final IconData icon;

  /// What is missing.
  final String title;

  /// How it gets filled.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: c.surfaceAlt, shape: BoxShape.circle),
            child: Icon(icon, size: 28, color: c.textTertiary),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: text.bodyStrong),
          if (hint != null) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(hint!, textAlign: TextAlign.center, style: text.caption.copyWith(height: 1.4)),
            ),
          ],
        ],
      ),
    );
  }
}

/// An informational line above the results.
class ResultsBanner extends StatelessWidget {
  /// Creates a banner.
  const ResultsBanner({super.key, required this.message, this.icon = Icons.info_outline_rounded});

  /// What the user should know.
  final String message;

  /// Kind of the message.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(MeetShapes.md)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: c.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: MeetText(c).caption.copyWith(color: c.textPrimary, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

/// A titled block of the processing tab.
class ResultsSection extends StatelessWidget {
  /// Creates a section.
  const ResultsSection({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
    required this.children,
  });

  /// Kind of the section.
  final IconData icon;

  /// Heading.
  final String title;

  /// One line on what the section holds.
  final String? description;

  /// Main action of the section, at the top right.
  final Widget? action;

  /// Content.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(MeetShapes.lg),
        border: Border.all(color: c.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: c.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.title.copyWith(fontSize: 16)),
                    if (description != null) ...[
                      const SizedBox(height: 4),
                      Text(description!, style: text.caption.copyWith(height: 1.4)),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[const SizedBox(width: 12), action!],
            ],
          ),
          if (children.isNotEmpty) ...[const SizedBox(height: 12), ...children],
        ],
      ),
    );
  }
}

/// A quiet line inside a section when it has nothing yet.
class ResultsHint extends StatelessWidget {
  /// Creates a hint.
  const ResultsHint(this.message, {super.key});

  /// What is missing or who can do it.
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(MeetShapes.md)),
      child: Text(message, style: MeetText(c).caption.copyWith(height: 1.4)),
    );
  }
}
