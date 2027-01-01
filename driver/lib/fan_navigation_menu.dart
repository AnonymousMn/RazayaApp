import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class FanNavigationMenu extends StatelessWidget {
  const FanNavigationMenu({
    super.key,
    required this.selectedPage,
    required this.onSelect,
    required this.onClose,
  });

  final int selectedPage;
  final ValueChanged<int> onSelect;
  final VoidCallback onClose;

  static const destinations = [
    (label: 'Home', icon: Icons.dashboard_outlined),
    (label: 'Trips', icon: Icons.route_outlined),
    (label: 'Transact', icon: Icons.swap_horiz),
    (label: 'More', icon: Icons.more_horiz),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = math
            .min(126.0, constraints.maxWidth * 0.42)
            .toDouble();
        final outerOffset = math
            .max(0.0, constraints.maxWidth / 2 - itemWidth / 2 - 12)
            .toDouble();
        final innerOffset = itemWidth / 2 + 8;
        const offsets = [
          (x: -1.0, y: 138.0, side: 'outer'),
          (x: -1.0, y: 208.0, side: 'inner'),
          (x: 1.0, y: 208.0, side: 'inner'),
          (x: 1.0, y: 138.0, side: 'outer'),
        ];
        return Stack(
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                child: ColoredBox(color: Colors.white.withValues(alpha: 0.22)),
              ),
            ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: const SizedBox.expand(),
              ),
            ),
            for (var index = 0; index < destinations.length; index++)
              Builder(
                builder: (context) {
                  final position = offsets[index];
                  final horizontalOffset = position.side == 'outer'
                      ? outerOffset
                      : innerOffset;
                  final centerX =
                      constraints.maxWidth / 2 + position.x * horizontalOffset;
                  final centerY = constraints.maxHeight - position.y;
                  return Positioned(
                    left: centerX - itemWidth / 2,
                    top: centerY - 23,
                    width: itemWidth,
                    height: 46,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 220 + index * 45),
                      curve: Curves.easeOutBack,
                      builder: (context, progress, child) => Opacity(
                        opacity: progress.clamp(0, 1).toDouble(),
                        child: Transform.translate(
                          offset: Offset(0, 14 * (1 - progress)),
                          child: child,
                        ),
                      ),
                      child: _FanDestination(
                        label: destinations[index].label,
                        icon: destinations[index].icon,
                        selected: selectedPage == index,
                        onTap: () => onSelect(index),
                      ),
                    ),
                  );
                },
              ),
            Positioned(
              left: constraints.maxWidth / 2 - 54,
              bottom: 14,
              width: 108,
              height: 46,
              child: _GlassButton(
                tooltip: 'Close navigation',
                icon: Icons.close,
                label: 'Close',
                onTap: onClose,
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _FanDestination extends StatelessWidget {
  const _FanDestination({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: selected ? 0.94 : 0.74),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected
                      ? green.withValues(alpha: 0.5)
                      : Colors.white.withValues(alpha: 0.92),
                ),
                boxShadow: [
                  BoxShadow(
                    color: dark.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: green, size: 19),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: dark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.check_circle, color: green, size: 14),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: Colors.white.withValues(alpha: 0.9),
          child: InkWell(
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: dark, size: 18),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
