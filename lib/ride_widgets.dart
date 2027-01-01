part of 'main.dart';

class _RouteCard extends StatefulWidget {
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
  State<_RouteCard> createState() => _RouteCardState();
}

class _RouteCardState extends State<_RouteCard> {
  static const _editActionWidth = 84.0;
  static const _maxRubberBandOffset = 24.0;
  double _offset = 0;
  double _dragPosition = 0;
  bool _isDragging = false;

  double _rubberBandOffset(double position) {
    if (position > 0) {
      return (position * 0.25).clamp(0, _maxRubberBandOffset).toDouble();
    }
    if (position < -_editActionWidth) {
      final overdrag = (-_editActionWidth - position) * 0.25;
      return -_editActionWidth -
          overdrag.clamp(0, _maxRubberBandOffset).toDouble();
    }
    return position;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragStart: (_) {
        setState(() {
          _isDragging = true;
          _dragPosition = _offset;
        });
      },
      onHorizontalDragUpdate: (details) {
        setState(() {
          _dragPosition += details.delta.dx;
          _offset = _rubberBandOffset(_dragPosition);
        });
      },
      onHorizontalDragEnd: (_) {
        setState(() {
          _isDragging = false;
          _offset = _offset < -24 ? -_editActionWidth : 0;
        });
      },
      onHorizontalDragCancel: () {
        setState(() {
          _isDragging = false;
          _offset = 0;
        });
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            if (_offset < -8)
              Positioned.fill(
                child: Container(
                  color: const Color(0xFFE3F1E4),
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: _editActionWidth,
                    child: TextButton(
                      onPressed: () {
                        setState(() => _offset = 0);
                        widget.onEdit();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: _green,
                        minimumSize: const Size(
                          _editActionWidth,
                          double.infinity,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit_outlined, size: 20),
                          SizedBox(height: 3),
                          Text('Edit'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedContainer(
              duration: _isDragging
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(_offset, 0, 0),
              child: _GlassCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: _RouteStop(
                        label: widget.originType,
                        location: widget.origin,
                        icon: _routeTypeIcon(widget.originType),
                        isOrigin: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 1,
                      height: 64,
                      color: const Color(0xFFDCE7DC),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _RouteStop(
                        label: widget.destinationType,
                        location: widget.destination,
                        icon: _routeTypeIcon(widget.destinationType),
                        isOrigin: false,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _routeTypeIcon(String type) {
  switch (type.toLowerCase()) {
    case 'home':
      return Icons.home_outlined;
    case 'school':
      return Icons.school_outlined;
    default:
      return Icons.place_outlined;
  }
}

class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.label,
    required this.location,
    required this.icon,
    required this.isOrigin,
  });

  final String label;
  final String location;
  final IconData icon;
  final bool isOrigin;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: isOrigin ? const ValueKey('route-origin-stop') : null,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isOrigin ? const Color(0xFFEAF5EB) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: isOrigin ? Border.all(color: const Color(0xFFD8EBD9)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 25,
                height: 25,
                decoration: BoxDecoration(
                  color: isOrigin
                      ? const Color(0xFFD8EBD9)
                      : const Color(0xFFF0F4F0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: isOrigin ? _green : _muted, size: 15),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  key: ValueKey(
                    isOrigin
                        ? 'route-origin-heading'
                        : 'route-destination-heading',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isOrigin ? _green : _muted,
                    fontSize: 12,
                    letterSpacing: 0.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            location,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              height: 1.15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteSelection {
  const _RouteSelection({
    required this.origin,
    required this.originType,
    required this.originLocation,
    required this.destination,
    required this.destinationType,
    required this.destinationLocation,
  });

  final String origin;
  final String originType;
  final OpenStreetMapPlace? originLocation;
  final String destination;
  final String destinationType;
  final OpenStreetMapPlace? destinationLocation;
}

class _RouteEditorDialog extends StatefulWidget {
  const _RouteEditorDialog({
    required this.origin,
    required this.destination,
    required this.originType,
    required this.destinationType,
    required this.originLocation,
    required this.destinationLocation,
    required this.geocodingService,
  });

  final String origin;
  final String destination;
  final String originType;
  final String destinationType;
  final OpenStreetMapPlace? originLocation;
  final OpenStreetMapPlace? destinationLocation;
  final OpenStreetMapGeocodingService geocodingService;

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
  late OpenStreetMapPlace? _originLocation = widget.originLocation;
  late OpenStreetMapPlace? _destinationLocation = widget.destinationLocation;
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
    Navigator.pop(
      context,
      _RouteSelection(
        origin: _originController.text.trim(),
        originType: _originType,
        originLocation: _originLocation,
        destination: _destinationController.text.trim(),
        destinationType: _destinationType,
        destinationLocation: _destinationLocation,
      ),
    );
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
            _OsmAddressField(
              controller: _originController,
              labelText: '$_originType address',
              icon: Icons.location_on_outlined,
              selectedLocation: _originLocation,
              geocodingService: widget.geocodingService,
              onLocationChanged: (location) =>
                  setState(() => _originLocation = location),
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
            _OsmAddressField(
              controller: _destinationController,
              labelText: '$_destinationType address',
              icon: Icons.flag_outlined,
              selectedLocation: _destinationLocation,
              geocodingService: widget.geocodingService,
              onLocationChanged: (location) =>
                  setState(() => _destinationLocation = location),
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

class _OsmAddressField extends StatefulWidget {
  const _OsmAddressField({
    required this.controller,
    required this.labelText,
    required this.icon,
    required this.selectedLocation,
    required this.geocodingService,
    required this.onLocationChanged,
  });

  final TextEditingController controller;
  final String labelText;
  final IconData icon;
  final OpenStreetMapPlace? selectedLocation;
  final OpenStreetMapGeocodingService geocodingService;
  final ValueChanged<OpenStreetMapPlace?> onLocationChanged;

  @override
  State<_OsmAddressField> createState() => _OsmAddressFieldState();
}

class _OsmAddressFieldState extends State<_OsmAddressField> {
  static const _debounceDuration = Duration(milliseconds: 900);
  final _focusNode = FocusNode();
  Timer? _debounce;
  List<OpenStreetMapPlace> _suggestions = const [];
  String? _errorMessage;
  int _searchGeneration = 0;
  bool _hasSearched = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    widget.onLocationChanged(null);
    _debounce?.cancel();
    final generation = ++_searchGeneration;
    if (query.trim().length < 3) {
      setState(() {
        _isLoading = false;
        _hasSearched = false;
        _errorMessage = null;
        _suggestions = const [];
      });
      return;
    }

    setState(() {
      _isLoading = false;
      _hasSearched = false;
      _errorMessage = null;
      _suggestions = const [];
    });
    _debounce = Timer(
      _debounceDuration,
      () => _search(query.trim(), generation),
    );
  }

  Future<void> _search(String query, int generation) async {
    if (!mounted || generation != _searchGeneration) return;
    setState(() => _isLoading = true);
    try {
      final suggestions = await widget.geocodingService.search(query);
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _suggestions = suggestions;
        _isLoading = false;
        _hasSearched = true;
      });
    } on OpenStreetMapException catch (error) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
        _hasSearched = true;
      });
    } on FormatException {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _errorMessage = 'OpenStreetMap returned invalid address results.';
        _isLoading = false;
        _hasSearched = true;
      });
    } on Exception {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _errorMessage = 'Could not search addresses. Check your connection.';
        _isLoading = false;
        _hasSearched = true;
      });
    }
  }

  void _selectLocation(OpenStreetMapPlace location) {
    _debounce?.cancel();
    _searchGeneration++;
    widget.controller.value = TextEditingValue(
      text: location.displayName,
      selection: TextSelection.collapsed(offset: location.displayName.length),
    );
    widget.onLocationChanged(location);
    setState(() {
      _suggestions = const [];
      _errorMessage = null;
      _isLoading = false;
    });
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final selectedLocation = widget.selectedLocation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          textCapitalization: TextCapitalization.words,
          onChanged: _onQueryChanged,
          decoration: InputDecoration(
            labelText: widget.labelText,
            prefixIcon: Icon(widget.icon),
            suffixIcon: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
        ),
        if (selectedLocation != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              'Selected coordinates: '
              '${selectedLocation.latitude.toStringAsFixed(5)}, '
              '${selectedLocation.longitude.toStringAsFixed(5)}',
              style: const TextStyle(
                color: _green,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 12),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
        if (!_isLoading &&
            _hasSearched &&
            _errorMessage == null &&
            _suggestions.isEmpty &&
            _focusNode.hasFocus &&
            widget.controller.text.trim().length >= 3)
          const Padding(
            padding: EdgeInsets.only(top: 8, left: 12),
            child: Text(
              'No matching places found.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        if (_suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final suggestion in _suggestions)
                    InkWell(
                      onTap: () => _selectLocation(suggestion),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: _green,
                              size: 19,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    suggestion.displayName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${suggestion.latitude.toStringAsFixed(5)}, '
                                    '${suggestion.longitude.toStringAsFixed(5)}',
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 6, left: 12),
          child: Text(
            'Address search by OpenStreetMap contributors',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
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
