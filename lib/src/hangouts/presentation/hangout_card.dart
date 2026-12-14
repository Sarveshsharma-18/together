import 'package:flutter/material.dart';

import '../domain/hangout.dart';
import 'hangout_vibe.dart';
import 'time_format.dart';

class HangoutCard extends StatelessWidget {
  const HangoutCard({
    super.key,
    required this.hangout,
    required this.currentUserId,
    required this.now,
    required this.onJoin,
    required this.onLeave,
    this.onTap,
  });

  final Hangout hangout;
  final String currentUserId;
  final DateTime now;
  final VoidCallback onJoin;
  final VoidCallback onLeave;

  /// Opens the details. Null makes the card static (as in the preview).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vibe = HangoutVibe.of(hangout.category);
    final joined = hangout.hasJoined(currentUserId);
    final hosting = hangout.isHostedBy(currentUserId);
    final highlighted = joined || hosting;

    return AnimatedContainer(
      key: ValueKey('hangout-${hangout.id}'),
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: highlighted
              ? vibe.color.withValues(alpha: 0.7)
              : scheme.outlineVariant.withValues(alpha: 0.45),
          width: highlighted ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (highlighted ? vibe.color : Colors.black).withValues(
              alpha: highlighted ? 0.16 : 0.05,
            ),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _content(theme, scheme, vibe, joined, hosting, highlighted),
          ),
        ),
      ),
    );
  }

  Widget _content(
    ThemeData theme,
    ColorScheme scheme,
    HangoutVibe vibe,
    bool joined,
    bool hosting,
    bool highlighted,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'vibe-${hangout.id}',
              child: VibeTile(vibe: vibe),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (highlighted) ...[
                    _Badge(
                      label: hosting ? 'You\'re hosting' : 'You\'re in',
                      icon: hosting ? Icons.star_rounded : Icons.check_rounded,
                      color: vibe.color,
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    hangout.title,
                    style: theme.textTheme.titleMedium?.copyWith(height: 1.2),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          hangout.place,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: _TimePill(startsAt: hangout.startsAt, now: now),
            ),
            const SizedBox(width: 12),
            _AvatarStack(
              attendeeIds: hangout.attendeeIds.toList(),
              currentUserId: currentUserId,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _CapacityBar(hangout: hangout, color: vibe.color),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SpotsLeft(hangout: hangout)),
            _ActionButton(
              joined: joined,
              hosting: hosting,
              full: hangout.isFull,
              onJoin: onJoin,
              onLeave: onLeave,
            ),
          ],
        ),
      ],
    );
  }
}

/// The rounded, gradient icon for a hangout's type.
class VibeTile extends StatelessWidget {
  const VibeTile({super.key, required this.vibe, this.size = 54});

  final HangoutVibe vibe;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size / 3),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(vibe.color, Colors.white, 0.25)!, vibe.color],
        ),
        boxShadow: [
          BoxShadow(
            color: vibe.color.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(vibe.icon, color: Colors.white, size: size * 0.52),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.icon, required this.color});

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 10, 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  const _TimePill({required this.startsAt, required this.now});

  final DateTime startsAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final soon = startsAt.difference(now) <= const Duration(minutes: 30);
    final fg = soon ? Colors.white : scheme.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: soon ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            soon ? Icons.bolt_rounded : Icons.schedule_rounded,
            size: 16,
            color: fg,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '${clockTime(startsAt)}  ·  ${relativeStart(startsAt, now)}',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.attendeeIds, required this.currentUserId});

  final List<String> attendeeIds;
  final String currentUserId;

  static const _size = 30.0;
  static const _overlap = 20.0;
  static const _maxShown = 4;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).colorScheme.surfaceContainerLowest;
    // Put "you" first so it's obvious you're in.
    final ids = [
      if (attendeeIds.contains(currentUserId)) currentUserId,
      ...attendeeIds.where((id) => id != currentUserId),
    ];
    final shown = ids.take(_maxShown).toList();
    final extra = ids.length - shown.length;
    final count = shown.length + (extra > 0 ? 1 : 0);

    Widget circle(Color color, String label) => Container(
      clipBehavior: Clip.antiAlias,
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: label.length > 2 ? 9 : 11,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );

    return SizedBox(
      width: count == 0 ? 0 : _size + (count - 1) * _overlap,
      height: _size,
      child: Stack(
        // Painted right to left, so the first face (you) sits on top.
        children: [
          if (extra > 0)
            Positioned(
              left: shown.length * _overlap,
              child: circle(const Color(0xFF3A3645), '+$extra'),
            ),
          for (var i = shown.length - 1; i >= 0; i--)
            Positioned(
              left: i * _overlap,
              child: shown[i] == currentUserId
                  ? circle(Theme.of(context).colorScheme.primary, 'You')
                  : circle(personColor(shown[i]), shown[i][0].toUpperCase()),
            ),
        ],
      ),
    );
  }
}

class _CapacityBar extends StatelessWidget {
  const _CapacityBar({required this.hangout, required this.color});

  final Hangout hangout;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = hangout.maxPeople == 0
        ? 0.0
        : (hangout.attendeeIds.length / hangout.maxPeople).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Stack(
        children: [
          Container(height: 8, color: scheme.surfaceContainerHighest),
          TweenAnimationBuilder<double>(
            tween: Tween(end: fill),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => FractionallySizedBox(
              widthFactor: value,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: hangout.isFull
                        ? [scheme.error, scheme.error]
                        : [Color.lerp(color, Colors.white, 0.3)!, color],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotsLeft extends StatelessWidget {
  const _SpotsLeft({required this.hangout});

  final Hangout hangout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final left = hangout.spotsLeft;
    final (label, color) = switch (left) {
      0 => ('Full', scheme.error),
      1 => ('1 spot left', scheme.tertiary),
      _ => ('$left spots left', scheme.onSurface),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.4),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: Text(
            label,
            key: ValueKey('spots-${hangout.id}-$left'),
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '${hangout.attendeeIds.length} of ${hangout.maxPeople} going',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.joined,
    required this.hosting,
    required this.full,
    required this.onJoin,
    required this.onLeave,
  });

  final bool joined;
  final bool hosting;
  final bool full;
  final VoidCallback onJoin;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final Widget button;
    if (hosting) {
      button = const SizedBox.shrink(key: ValueKey('hosting'));
    } else if (joined) {
      button = OutlinedButton.icon(
        key: const ValueKey('leave'),
        onPressed: onLeave,
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text('Leave'),
      );
    } else {
      // A full hangout can't be joined: the button is disabled, and the
      // controller and repository refuse it too.
      button = FilledButton.icon(
        key: ValueKey(full ? 'full' : 'join'),
        onPressed: full ? null : onJoin,
        icon: Icon(full ? Icons.block_rounded : Icons.add_rounded, size: 18),
        label: Text(full ? 'Full' : 'Join'),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: button,
    );
  }
}
