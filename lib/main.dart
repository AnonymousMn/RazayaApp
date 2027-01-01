import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'open_street_map.dart';

part 'schedule_pages.dart';
part 'home_widgets.dart';
part 'profile_page.dart';
part 'ride_widgets.dart';
part 'messaging_page.dart';
part 'common_widgets.dart';
part 'painters.dart';
part 'login_page.dart';

const _green = Color(0xFF087D0B);
const _lightGreen = Color(0xFF4CAF27);
const _ink = Color(0xFF101010);
const _muted = Color(0xFF526157);
const _previewActionDelay = Duration(milliseconds: 700);

const _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
];

void main() {
  runApp(const MyApp());
}

Future<Uint8List?> _pickProfilePhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return null;

  try {
    final image = await ImagePicker().pickImage(
      source: source,
      imageQuality: 80,
    );
    return image == null ? null : await image.readAsBytes();
  } on PlatformException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Could not open the camera or photo library.',
          ),
        ),
      );
    }
  } on Exception catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load the selected photo: $error')),
      );
    }
  }
  return null;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.geocodingService});

  final OpenStreetMapGeocodingService? geocodingService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MySkoller Ride',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _green,
          primary: _green,
          onSurface: _ink,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F8F4),
        useMaterial3: true,
        fontFamily: 'Roboto',
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.78),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFB7CDB9)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFB7CDB9)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _green, width: 2),
          ),
        ),
      ),
      home: _AppStartupGate(geocodingService: geocodingService),
    );
  }
}

class _AppStartupGate extends StatefulWidget {
  const _AppStartupGate({this.geocodingService});

  final OpenStreetMapGeocodingService? geocodingService;

  @override
  State<_AppStartupGate> createState() => _AppStartupGateState();
}

class _AppStartupGateState extends State<_AppStartupGate> {
  bool _isReady = false;
  bool _hasEnteredPreview = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(_previewActionDelay, () {
      if (mounted) setState(() => _isReady = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isReady && _hasEnteredPreview) {
      return RideHomePage(
        onLogout: () => setState(() => _hasEnteredPreview = false),
        geocodingService: widget.geocodingService,
      );
    }
    if (_isReady) {
      return _LoginPage(
        onContinue: () => setState(() => _hasEnteredPreview = true),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFEDF5EF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF4EC), Color(0xFFF8FBF8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE3F1E4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.directions_bus_rounded,
                    color: _green,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Getting your ride ready',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Preview mode · server sync is not configured',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
                const SizedBox(height: 20),
                const _StartupSkeleton(key: ValueKey('startup-skeleton')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RideHomePage extends StatefulWidget {
  const RideHomePage({
    super.key,
    required this.onLogout,
    this.geocodingService,
  });

  final VoidCallback onLogout;
  final OpenStreetMapGeocodingService? geocodingService;

  @override
  State<RideHomePage> createState() => _RideHomePageState();
}

class _RideHomePageState extends State<RideHomePage> {
  String _origin = 'Soshanguve';
  String _destination = 'Pretoria Boys';
  OpenStreetMapPlace? _originLocation;
  OpenStreetMapPlace? _destinationLocation;
  String _originType = 'Home';
  String _destinationType = 'School';
  String _rideStatus = 'Awaiting confirmation';
  String _fullName = 'Guest';
  String _address = '';
  String _phoneNumber = '';
  String _email = '';
  Uint8List? _profilePhoto;
  int _selectedTabIndex = 0;
  bool _isUpdatingRide = false;
  bool _isPaying = false;
  bool _isProfileSettingsOpen = false;
  bool _isProfileSettingsMounted = false;
  int _profileEditSession = 0;
  late final _geocodingService =
      widget.geocodingService ?? OpenStreetMapGeocodingService();

  @override
  void dispose() {
    if (widget.geocodingService == null) _geocodingService.dispose();
    super.dispose();
  }

  bool get _isProfileComplete =>
      _fullName.trim().split(RegExp(r'\s+')).length >= 2 &&
      _address.trim().isNotEmpty &&
      _phoneNumber.trim().isNotEmpty &&
      _email.trim().isNotEmpty;

  String get _missingProfileDetails {
    final missing = <String>[];
    if (_fullName.trim().split(RegExp(r'\s+')).length < 2) {
      missing.add('full name');
    }
    if (_address.trim().isEmpty) missing.add('address');
    if (_phoneNumber.trim().isEmpty) missing.add('phone number');
    if (_email.trim().isEmpty) missing.add('email');
    return missing.join(', ');
  }

  String get _firstName {
    final name = _fullName.trim();
    return name.isEmpty ? 'Guest' : name.split(RegExp(r'\s+')).first;
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good Morning,';
    if (hour >= 12 && hour < 17) return 'Good Afternoon,';
    if (hour >= 17 && hour < 21) return 'Good Evening,';
    return 'Good Night,';
  }

  void _editProfile() {
    if (_isProfileSettingsOpen) return;
    setState(() {
      _isProfileSettingsOpen = true;
      _isProfileSettingsMounted = true;
      _profileEditSession++;
    });
  }

  void _saveProfile(_ProfileData profile) {
    setState(() {
      _fullName = profile.fullName;
      _address = profile.address;
      _isProfileSettingsOpen = false;
      if (profile.address.isNotEmpty) {
        if (_originType == 'Home') {
          if (_origin != profile.address) _originLocation = null;
          _origin = profile.address;
        } else if (_destinationType == 'Home') {
          if (_destination != profile.address) _destinationLocation = null;
          _destination = profile.address;
        }
      }
      _phoneNumber = profile.phoneNumber;
      _email = profile.email;
      _profilePhoto = profile.photo;
    });
    _showMessage('Profile updated in preview; not synced to a server.');
  }

  void _closeProfileSettings() {
    if (!_isProfileSettingsOpen) return;
    setState(() => _isProfileSettingsOpen = false);
  }

  Future<void> _editRoute() async {
    final updatedRoute = await showDialog<_RouteSelection>(
      context: context,
      builder: (context) => _RouteEditorDialog(
        origin: _origin,
        destination: _destination,
        originType: _originType,
        destinationType: _destinationType,
        originLocation: _originLocation,
        destinationLocation: _destinationLocation,
        geocodingService: _geocodingService,
      ),
    );

    if (updatedRoute != null &&
        updatedRoute.origin.isNotEmpty &&
        updatedRoute.destination.isNotEmpty) {
      setState(() {
        _origin = updatedRoute.origin;
        _originType = updatedRoute.originType;
        _destination = updatedRoute.destination;
        _destinationType = updatedRoute.destinationType;
        _originLocation = updatedRoute.originLocation;
        _destinationLocation = updatedRoute.destinationLocation;
        if (_originType == 'Home') {
          _address = _origin;
        } else if (_destinationType == 'Home') {
          _address = _destination;
        }
      });
      _showMessage('Route updated in preview; not synced to a server.');
    }
  }

  Future<void> _updateRideResponse(String status) async {
    if (_isUpdatingRide) return;
    setState(() => _isUpdatingRide = true);
    await Future<void>.delayed(_previewActionDelay);
    if (!mounted) return;

    setState(() {
      _rideStatus = status;
      _isUpdatingRide = false;
    });
    _showMessage('Ride response updated in preview; not sent to a driver.');
  }

  Future<void> _previewPayment() async {
    if (_isPaying) return;
    setState(() => _isPaying = true);
    await Future<void>.delayed(_previewActionDelay);
    if (!mounted) return;

    setState(() => _isPaying = false);
    _showMessage('Payment preview only; no payment or server sync was made.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isProfileSettingsMounted,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _closeProfileSettings();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFEDF5EF),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            return ClipRect(
              child: Stack(
                children: [
                  if (_isProfileSettingsMounted)
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeInOutCubic,
                      top: 0,
                      bottom: 0,
                      left: _isProfileSettingsOpen ? 0 : -screenWidth,
                      width: screenWidth,
                      onEnd: () {
                        if (!_isProfileSettingsOpen &&
                            _isProfileSettingsMounted) {
                          setState(() => _isProfileSettingsMounted = false);
                        }
                      },
                      child: _EditProfilePage(
                        key: ValueKey(_profileEditSession),
                        fullName: _fullName,
                        address: _address,
                        phoneNumber: _phoneNumber,
                        email: _email,
                        photo: _profilePhoto,
                        onSave: _saveProfile,
                        onCancel: _closeProfileSettings,
                        onLogout: widget.onLogout,
                      ),
                    ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeInOutCubic,
                    top: 0,
                    bottom: 0,
                    left: _isProfileSettingsOpen ? screenWidth : 0,
                    width: screenWidth,
                    child: _buildHomeScreen(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHomeScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF5EF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF4EC), Color(0xFFF8FBF8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const _PreviewModeBanner(),
              Expanded(
                child: IndexedStack(
                  index: _selectedTabIndex,
                  children: [
                    _buildRideTab(),
                    _WeeklySchedulePage(
                      origin: _origin,
                      destination: _destination,
                      originType: _originType,
                      destinationType: _destinationType,
                      rideStatus: _rideStatus,
                      onOpenRide: () => setState(() => _selectedTabIndex = 0),
                    ),
                    _FareBalancePage(
                      isPaying: _isPaying,
                      onPay: _previewPayment,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _MorphingNavigationPill(
        selectedIndex: _selectedTabIndex,
        onSelected: (index) => setState(() => _selectedTabIndex = index),
      ),
    );
  }

  Widget _buildRideTab() {
    return _ScrollMotionView(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        child: Column(
          children: [
            _WelcomeHeader(
              firstName: _firstName,
              greeting: _greeting,
              onProfile: _isProfileComplete ? _editProfile : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              child: Column(
                children: [
                  if (!_isProfileComplete) ...[
                    _ScrollSquashCard(
                      child: _ProfileCard(
                        fullName: _fullName,
                        photo: _profilePhoto,
                        isComplete: false,
                        missingDetails: _missingProfileDetails,
                        onPressed: _editProfile,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _ScrollSquashCard(
                    animationKey: const ValueKey('route-card-squash'),
                    child: _RouteCard(
                      origin: _origin,
                      destination: _destination,
                      originType: _originType,
                      destinationType: _destinationType,
                      onEdit: _editRoute,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ScrollSquashCard(
                    child: _ConfirmRideCard(
                      rideStatus: _rideStatus,
                      isUpdating: _isUpdatingRide,
                      onSkip: () => _updateRideResponse('Ride Skipped'),
                      onConfirm: () => _updateRideResponse('Pickup Confirmed'),
                      onEditResponse: () {
                        setState(() => _rideStatus = 'Awaiting confirmation');
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ScrollSquashCard(
                    child: _ArrivalWidget(
                      origin: _origin,
                      destination: _destination,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _ContactButton(
                          icon: Icons.call_outlined,
                          label: 'Call driver',
                          onPressed: () =>
                              _showMessage('Calling David Makhubela…'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ContactButton(
                          icon: Icons.chat_bubble_outline,
                          label: 'Message Driver',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => DriverMessagingPage(
                                pickupAddress: _origin,
                                pickupLocation: _originLocation,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
