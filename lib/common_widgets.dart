part of 'main.dart';

class _PreviewModeBanner extends StatelessWidget {
  const _PreviewModeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      color: const Color(0xFFE6F0E7),
      child: const Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: _green, size: 17),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Preview mode · changes are not synced',
              style: TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingLabel extends StatelessWidget {
  const _LoadingLabel({required this.label, this.indicatorColor});

  final String label;
  final Color? indicatorColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: indicatorColor,
          ),
        ),
        const SizedBox(width: 9),
        Text(label),
      ],
    );
  }
}

class _StartupSkeleton extends StatefulWidget {
  const _StartupSkeleton({super.key});

  @override
  State<_StartupSkeleton> createState() => _StartupSkeletonState();
}

class _StartupSkeletonState extends State<_StartupSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 900),
    vsync: this,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) =>
            Opacity(opacity: 0.58 + _controller.value * 0.32, child: child),
        child: const Column(
          children: [
            _StartupSkeletonCard(),
            SizedBox(height: 10),
            _StartupSkeletonCard(),
          ],
        ),
      ),
    );
  }
}

class _StartupSkeletonCard extends StatelessWidget {
  const _StartupSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFDDEBDD),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(
                  widthFactor: 0.72,
                  child: Container(
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDEBDD),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FractionallySizedBox(
                  widthFactor: 0.48,
                  child: Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7EEE7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MorphingNavigationPill extends StatelessWidget {
  const _MorphingNavigationPill({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _destinations = <_NavigationDestination>[
    _NavigationDestination(
      label: 'Ride',
      icon: Icons.directions_bus_outlined,
      selectedIcon: Icons.directions_bus_rounded,
    ),
    _NavigationDestination(
      label: 'Schedule',
      icon: Icons.calendar_view_week_outlined,
      selectedIcon: Icons.calendar_view_week_rounded,
    ),
    _NavigationDestination(
      label: 'Fare',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth - 12;
            final pillWidth = availableWidth < 180
                ? 180.0
                : availableWidth > 320
                ? 320.0
                : availableWidth;
            final selectedWidth = pillWidth * 0.56;
            final unselectedWidth = pillWidth * 0.22;

            return Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FBF8),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: const Color(0xFFDCE9DC)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x180C5B12),
                      blurRadius: 16,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var index = 0; index < _destinations.length; index++)
                      _NavigationPillItem(
                        key: ValueKey(
                          'navigation-${_destinations[index].label.toLowerCase()}',
                        ),
                        destination: _destinations[index],
                        isSelected: index == selectedIndex,
                        width: index == selectedIndex
                            ? selectedWidth
                            : unselectedWidth,
                        onTap: () => onSelected(index),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NavigationDestination {
  const _NavigationDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _NavigationPillItem extends StatelessWidget {
  const _NavigationPillItem({
    super.key,
    required this.destination,
    required this.isSelected,
    required this.width,
    required this.onTap,
  });

  final _NavigationDestination destination;
  final bool isSelected;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = isSelected ? Colors.white : _muted;
    return Semantics(
      button: true,
      selected: isSelected,
      label: destination.label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeInOutCubic,
        width: width,
        height: 52,
        decoration: BoxDecoration(
          color: isSelected ? _green : Colors.transparent,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(28),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isSelected ? destination.selectedIcon : destination.icon,
                    color: foregroundColor,
                    size: 21,
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOutCubic,
                    alignment: Alignment.centerLeft,
                    child: isSelected
                        ? Padding(
                            padding: const EdgeInsets.only(left: 7),
                            child: Text(
                              destination.label,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _ink,
          side: const BorderSide(color: _lightGreen, width: 1),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(48, 48),
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child, this.padding = EdgeInsets.zero})
    : height = null;

  final Widget child;
  final double? height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF315D35).withValues(alpha: 0.14),
            offset: const Offset(0, 8),
            blurRadius: 24,
            spreadRadius: -3,
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.7),
            offset: const Offset(-1, -1),
            blurRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: height,
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.72),
              borderRadius: radius,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.95),
                width: 1.2,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ScrollMotionView extends StatefulWidget {
  const _ScrollMotionView({required this.child});

  final Widget child;

  @override
  State<_ScrollMotionView> createState() => _ScrollMotionViewState();
}

class _ScrollMotionViewState extends State<_ScrollMotionView> {
  bool _isScrolling = false;
  ScrollDirection _direction = ScrollDirection.idle;

  bool _handleScrollNotification(ScrollNotification notification) {
    var isScrolling = _isScrolling;
    var direction = _direction;

    if (notification is ScrollStartNotification) {
      isScrolling = true;
    } else if (notification is UserScrollNotification) {
      direction = notification.direction;
      isScrolling = direction != ScrollDirection.idle;
    } else if (notification is ScrollEndNotification) {
      isScrolling = false;
      direction = ScrollDirection.idle;
    }

    if (isScrolling != _isScrolling || direction != _direction) {
      setState(() {
        _isScrolling = isScrolling;
        _direction = direction;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return _ScrollMotionData(
      isScrolling: _isScrolling,
      direction: _direction,
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: widget.child,
      ),
    );
  }
}

class _ScrollMotionData extends InheritedWidget {
  const _ScrollMotionData({
    required this.isScrolling,
    required this.direction,
    required super.child,
  });

  final bool isScrolling;
  final ScrollDirection direction;

  static _ScrollMotionData? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_ScrollMotionData>();
  }

  @override
  bool updateShouldNotify(_ScrollMotionData oldWidget) =>
      isScrolling != oldWidget.isScrolling || direction != oldWidget.direction;
}

class _ScrollSquashCard extends StatelessWidget {
  const _ScrollSquashCard({this.animationKey, required this.child});

  final Key? animationKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = _ScrollMotionData.maybeOf(context);
    final isScrolling = motion?.isScrolling ?? false;
    final isReverse = motion?.direction == ScrollDirection.reverse;
    final scaleX = !isScrolling
        ? 1.0
        : isReverse
        ? 0.99
        : 1.01;
    final scaleY = !isScrolling
        ? 1.0
        : isReverse
        ? 1.02
        : 0.98;

    return AnimatedContainer(
      key: animationKey,
      duration: Duration(milliseconds: isScrolling ? 110 : 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
      child: child,
    );
  }
}
