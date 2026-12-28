part of 'main.dart';

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.origin,
    required this.destination,
    required this.originType,
    required this.destinationType,
    required this.onEdit,
  });

  final String origin;
  final String destination;
  final String originType;
  final String destinationType;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 15, 12, 15),
      child: Row(
        children: [
          const SizedBox(
            width: 30,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.radio_button_checked, color: _green, size: 18),
                SizedBox(height: 4),
                SizedBox(height: 15, child: VerticalDivider(width: 1)),
                SizedBox(height: 4),
                Icon(Icons.location_on_outlined, color: _ink, size: 20),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PICKUP · ${originType.toUpperCase()}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  origin,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'DROP-OFF · ${destinationType.toUpperCase()}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  destination,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: onEdit,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: const Color(0xFFF5F8F5),
              foregroundColor: _ink,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }
}

class _RouteEditorDialog extends StatefulWidget {
  const _RouteEditorDialog({
    required this.origin,
    required this.destination,
    required this.originType,
    required this.destinationType,
  });

  final String origin;
  final String destination;
  final String originType;
  final String destinationType;

  @override
  State<_RouteEditorDialog> createState() => _RouteEditorDialogState();
}

class _RouteEditorDialogState extends State<_RouteEditorDialog> {
  late final _originController = TextEditingController(text: widget.origin);
  late final _destinationController = TextEditingController(
    text: widget.destination,
  );
  late String _originType = widget.originType;
  late String _destinationType = widget.destinationType;
  bool _isSaving = false;

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    FocusScope.of(context).unfocus();
    await Future<void>.delayed(_previewActionDelay);
    if (!mounted) return;
    Navigator.pop(context, [
      _originController.text.trim(),
      _originType,
      _destinationController.text.trim(),
      _destinationType,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pickup and drop-off'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _originType,
              decoration: const InputDecoration(labelText: 'Pickup type'),
              items: const ['Home', 'School', 'Other']
                  .map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _originType = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _originController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: '$_originType address',
                prefixIcon: const Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _destinationType,
              decoration: const InputDecoration(labelText: 'Drop-off type'),
              items: const ['Home', 'School', 'Other']
                  .map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _destinationType = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _destinationController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: '$_destinationType address',
                prefixIcon: const Icon(Icons.flag_outlined),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const _LoadingLabel(
                  label: 'Saving preview…',
                  indicatorColor: Colors.white,
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}

class _ArrivalWidget extends StatelessWidget {
  const _ArrivalWidget({required this.origin, required this.destination});

  final String origin;
  final String destination;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TRIP PROGRESS',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      '4.2 km to finish',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F6E8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '18 min',
                      style: TextStyle(
                        color: _green,
                        fontSize: 22,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'ETA 6:30 AM',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label:
                'Vehicle is 4.2 kilometres from $destination, estimated arrival in 18 minutes',
            excludeSemantics: true,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final carLeft = (constraints.maxWidth * 0.66 - 17).clamp(
                  0.0,
                  constraints.maxWidth - 34,
                );
                return SizedBox(
                  height: 38,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Positioned(
                        left: 8,
                        right: 8,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCE9DC),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        child: Container(
                          width: constraints.maxWidth * 0.66,
                          height: 5,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_lightGreen, _green],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      Positioned(
                        left: carLeft,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFDCEED9),
                              width: 1,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x260C5B12),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.directions_car_filled_rounded,
                            color: _green,
                            size: 19,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: Container(
                          width: 23,
                          height: 23,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F8F3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.flag_rounded,
                            color: _green,
                            size: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  origin,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                destination,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _green,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfirmRideCard extends StatelessWidget {
  const _ConfirmRideCard({
    required this.rideStatus,
    required this.isUpdating,
    required this.onSkip,
    required this.onConfirm,
    required this.onEditResponse,
  });

  final String rideStatus;
  final bool isUpdating;
  final VoidCallback onSkip;
  final VoidCallback onConfirm;
  final VoidCallback onEditResponse;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Confirm your ride',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Slide the bus to respond.',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          if (isUpdating) ...[
            const _LoadingLabel(label: 'Updating ride preview…'),
            const SizedBox(height: 14),
          ] else if (rideStatus == 'Awaiting confirmation') ...[
            _RideActions(onSkip: onSkip, onConfirm: onConfirm),
            const SizedBox(height: 14),
          ],
          Semantics(
            button: !isUpdating && rideStatus != 'Awaiting confirmation',
            hint: isUpdating
                ? 'Updating ride response'
                : rideStatus == 'Awaiting confirmation'
                ? null
                : 'Tap to change your ride response',
            child: GestureDetector(
              key: const ValueKey('ride-confirmation-status'),
              behavior: HitTestBehavior.opaque,
              onTap: isUpdating || rideStatus == 'Awaiting confirmation'
                  ? null
                  : onEditResponse,
              child: _DriverStatus(rideStatus: rideStatus),
            ),
          ),
        ],
      ),
    );
  }
}

class _RideActions extends StatefulWidget {
  const _RideActions({required this.onSkip, required this.onConfirm});

  final VoidCallback onSkip;
  final VoidCallback onConfirm;

  @override
  State<_RideActions> createState() => _RideActionsState();
}

class _RideActionsState extends State<_RideActions> {
  static const _thumbWidth = 50.0;
  static const _initialFraction = 0.5;
  double _thumbFraction = _initialFraction;
  double _dragStartFraction = _initialFraction;
  double _dragStartX = 0;
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxThumbLeft = (constraints.maxWidth - _thumbWidth).clamp(
          0.0,
          double.infinity,
        );
        final thumbLeft = _thumbFraction * maxThumbLeft;

        return Semantics(
          slider: true,
          label: 'Ride confirmation. Slide to skip or confirm today’s pickup.',
          value: _thumbFraction < 0.5
              ? 'Move left to skip this ride'
              : 'Move right to confirm pickup',
          increasedValue: 'Confirm pickup',
          decreasedValue: 'Skip this ride',
          onDecrease: widget.onSkip,
          onIncrease: widget.onConfirm,
          child: GestureDetector(
            key: const ValueKey('ride-confirm-slider'),
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (details) {
              _dragStartFraction = _thumbFraction;
              _dragStartX = details.localPosition.dx;
              setState(() => _isDragging = true);
            },
            onHorizontalDragUpdate: (details) {
              if (maxThumbLeft == 0) return;
              final startLeft = _dragStartFraction * maxThumbLeft;
              final nextLeft =
                  (startLeft + details.localPosition.dx - _dragStartX).clamp(
                    0.0,
                    maxThumbLeft,
                  );
              setState(() => _thumbFraction = nextLeft / maxThumbLeft);
            },
            onHorizontalDragEnd: (details) {
              final shouldSkip = _thumbFraction <= 0.16;
              final shouldConfirm = _thumbFraction >= 0.84;
              setState(() {
                _isDragging = false;
                _thumbFraction = _initialFraction;
              });
              if (shouldSkip) {
                widget.onSkip();
              } else if (shouldConfirm) {
                widget.onConfirm();
              }
            },
            onHorizontalDragCancel: () {
              setState(() {
                _isDragging = false;
                _thumbFraction = _initialFraction;
              });
            },
            child: SizedBox(
              height: 64,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Stack(
                  children: [
                    const Row(
                      children: [
                        Expanded(
                          child: ColoredBox(
                            color: Color(0xFFF8F8F8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.keyboard_double_arrow_left,
                                  color: Color(0xFFD0D0D0),
                                  size: 20,
                                ),
                                SizedBox(width: 4),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Skip',
                                      style: TextStyle(
                                        color: _muted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Text(
                                      'This ride',
                                      style: TextStyle(
                                        color: _muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: ColoredBox(
                            color: _green,
                            child: Row(
                              children: [
                                SizedBox(width: 76),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Confirm Pickup',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        "I'll be ready",
                                        style: TextStyle(
                                          color: Color(0xFFE5F4E2),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_double_arrow_right,
                                  color: Color(0xFF69C842),
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    AnimatedPositioned(
                      duration: _isDragging
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      left: thumbLeft,
                      top: 5,
                      bottom: 5,
                      width: _thumbWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF075F08),
                          border: Border.all(
                            color: const Color(0xFF74CB58),
                            width: 2,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x26000000),
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.directions_bus_outlined,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DriverStatus extends StatelessWidget {
  const _DriverStatus({required this.rideStatus});

  final String rideStatus;

  @override
  Widget build(BuildContext context) {
    final isReady = rideStatus == 'Pickup Confirmed';
    final isNotReady = rideStatus == 'Ride Skipped';
    final statusColor = isReady
        ? _green
        : isNotReady
        ? const Color(0xFFB3261E)
        : const Color(0xFF80530D);
    final statusIcon = isReady
        ? Icons.check
        : isNotReady
        ? Icons.close
        : Icons.schedule;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.55),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 55,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xFFDDEEDF),
                  child: Icon(Icons.person_outline, color: _green, size: 30),
                ),
                Positioned(
                  right: 1,
                  bottom: 0,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Container(
                      key: ValueKey(rideStatus),
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(
                        color: statusColor,
                        border: Border.all(color: Colors.white, width: 1.5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(statusIcon, color: Colors.white, size: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(width: 1, height: 48, color: const Color(0xFFB5D6A9)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.25),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    rideStatus,
                    key: ValueKey(rideStatus),
                    maxLines: 2,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Driver: David Makhubela',
                  maxLines: 2,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Arriving by 06:30 AM',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
