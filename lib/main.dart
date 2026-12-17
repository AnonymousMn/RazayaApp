import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

const _green = Color(0xFF087D0B);
const _lightGreen = Color(0xFF4CAF27);
const _ink = Color(0xFF101010);
const _muted = Color(0xFF526157);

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
  const MyApp({super.key});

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
      home: const RideHomePage(),
    );
  }
}

class RideHomePage extends StatefulWidget {
  const RideHomePage({super.key});

  @override
  State<RideHomePage> createState() => _RideHomePageState();
}

class _RideHomePageState extends State<RideHomePage> {
  String _origin = 'Soshanguve';
  String _destination = 'Pretoria Boys';
  String _originType = 'Home';
  String _destinationType = 'School';
  String _rideStatus = 'Awaiting confirmation';
  String _fullName = 'Thami';
  String _address = '';
  String _phoneNumber = '';
  String _email = '';
  Uint8List? _profilePhoto;
  int _selectedTabIndex = 0;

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
    return name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;
  }

  Future<void> _editProfile() async {
    final profile = await Navigator.of(context).push<_ProfileData>(
      MaterialPageRoute<_ProfileData>(
        builder: (context) => _EditProfilePage(
          fullName: _fullName,
          address: _address,
          phoneNumber: _phoneNumber,
          email: _email,
          photo: _profilePhoto,
        ),
      ),
    );
    if (profile == null) return;
    setState(() {
      _fullName = profile.fullName;
      _address = profile.address;
      if (profile.address.isNotEmpty) {
        if (_originType == 'Home') {
          _origin = profile.address;
        } else if (_destinationType == 'Home') {
          _destination = profile.address;
        }
      }
      _phoneNumber = profile.phoneNumber;
      _email = profile.email;
      _profilePhoto = profile.photo;
    });
  }

  Future<void> _editRoute() async {
    final originController = TextEditingController(text: _origin);
    final destinationController = TextEditingController(text: _destination);
    var originType = _originType;
    var destinationType = _destinationType;
    final updatedRoute = await showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Pickup and drop-off'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: originType,
                  decoration: const InputDecoration(labelText: 'Pickup type'),
                  items: const ['Home', 'School', 'Other']
                      .map(
                        (type) =>
                            DropdownMenuItem(value: type, child: Text(type)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => originType = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: originController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: '$originType address',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  initialValue: destinationType,
                  decoration: const InputDecoration(labelText: 'Drop-off type'),
                  items: const ['Home', 'School', 'Other']
                      .map(
                        (type) =>
                            DropdownMenuItem(value: type, child: Text(type)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => destinationType = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: destinationController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: '$destinationType address',
                    prefixIcon: const Icon(Icons.flag_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                FocusScope.of(context).unfocus();
                Navigator.pop(context, [
                  originController.text.trim(),
                  originType,
                  destinationController.text.trim(),
                  destinationType,
                ]);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (updatedRoute != null &&
        updatedRoute.length == 4 &&
        updatedRoute[0].isNotEmpty &&
        updatedRoute[2].isNotEmpty) {
      setState(() {
        _origin = updatedRoute[0];
        _originType = updatedRoute[1];
        _destination = updatedRoute[2];
        _destinationType = updatedRoute[3];
        if (_originType == 'Home') {
          _address = _origin;
        } else if (_destinationType == 'Home') {
          _address = _destination;
        }
      });
    }
    originController.dispose();
    destinationController.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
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
                onPay: () =>
                    _showMessage('Payment setup is not connected yet.'),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTabIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedTabIndex = index),
        backgroundColor: const Color(0xFFF8FBF8),
        indicatorColor: const Color(0xFFDDEEDF),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.directions_bus_outlined),
            selectedIcon: Icon(Icons.directions_bus_rounded),
            label: 'Ride',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_view_week_outlined),
            selectedIcon: Icon(Icons.calendar_view_week_rounded),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Fare',
          ),
        ],
      ),
    );
  }

  Widget _buildRideTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _WelcomeHeader(
            firstName: _firstName,
            onProfile: _isProfileComplete ? _editProfile : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            child: Column(
              children: [
                _ProfileCard(
                  fullName: _fullName,
                  photo: _profilePhoto,
                  isComplete: _isProfileComplete,
                  missingDetails: _missingProfileDetails,
                  onPressed: _editProfile,
                ),
                const SizedBox(height: 16),
                _RouteCard(
                  origin: _origin,
                  destination: _destination,
                  originType: _originType,
                  destinationType: _destinationType,
                  onEdit: _editRoute,
                ),
                const SizedBox(height: 16),
                _ConfirmRideCard(
                  rideStatus: _rideStatus,
                  onSkip: () {
                    setState(() => _rideStatus = 'Ride Skipped');
                    _showMessage('This ride has been skipped.');
                  },
                  onConfirm: () {
                    setState(() => _rideStatus = 'Pickup Confirmed');
                    _showMessage('Pickup confirmed. Your driver is ready.');
                  },
                ),
                const SizedBox(height: 16),
                _ArrivalWidget(origin: _origin, destination: _destination),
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
                            builder: (context) => const DriverMessagingPage(),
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
    );
  }
}

class _WeeklySchedulePage extends StatelessWidget {
  const _WeeklySchedulePage({
    required this.origin,
    required this.destination,
    required this.originType,
    required this.destinationType,
    required this.rideStatus,
    required this.onOpenRide,
  });

  final String origin;
  final String destination;
  final String originType;
  final String destinationType;
  final String rideStatus;
  final VoidCallback onOpenRide;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final friday = monday.add(const Duration(days: 4));
    final dateRange = monday.month == friday.month
        ? '${_monthName(monday.month)} ${monday.day}–${friday.day}'
        : '${_monthName(monday.month)} ${monday.day} – ${_monthName(friday.month)} ${friday.day}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        const Text(
          'WEEKLY OVERVIEW',
          style: TextStyle(
            color: _green,
            fontSize: 12,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            'Your school rides',
            style: TextStyle(
              color: _ink,
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Plan ahead and know what is coming up.',
          style: TextStyle(color: _muted, fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 18),
        _GlassCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F1E4),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  color: _green,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Week of $dateRange',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Monday to Friday · 2 rides each day',
                      style: TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Sample times shown for preview',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 22),
        ...List<Widget>.generate(5, (index) {
          final date = monday.add(Duration(days: index));
          final isToday = date == today;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _ScheduleDayCard(
              date: date,
              dayName: _weekdays[index],
              isToday: isToday,
              origin: origin,
              destination: destination,
              originType: originType,
              destinationType: destinationType,
              morningStatus: isToday
                  ? rideStatus
                  : date.isBefore(today)
                  ? 'Completed'
                  : 'Scheduled',
              returnStatus: date.isBefore(today) ? 'Completed' : 'Scheduled',
              onOpenRide: isToday ? onOpenRide : null,
            ),
          );
        }),
      ],
    );
  }
}

class _FareBalancePage extends StatelessWidget {
  const _FareBalancePage({required this.onPay});

  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        const Text(
          'FARE ACCOUNT',
          style: TextStyle(
            color: _green,
            fontSize: 12,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            'Fare balance',
            style: TextStyle(
              color: _ink,
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'View what you owe for your rides.',
          style: TextStyle(color: _muted, fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 22),
        _GlassCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Balance due',
                style: TextStyle(
                  color: _muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'R 250.00',
                style: TextStyle(
                  color: _ink,
                  fontSize: 34,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Example balance',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: onPay,
          icon: const Icon(Icons.payments_outlined),
          label: const Text('Pay balance'),
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: _green,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScheduleDayCard extends StatelessWidget {
  const _ScheduleDayCard({
    required this.date,
    required this.dayName,
    required this.isToday,
    required this.origin,
    required this.destination,
    required this.originType,
    required this.destinationType,
    required this.morningStatus,
    required this.returnStatus,
    required this.onOpenRide,
  });

  final DateTime date;
  final String dayName;
  final bool isToday;
  final String origin;
  final String destination;
  final String originType;
  final String destinationType;
  final String morningStatus;
  final String returnStatus;
  final VoidCallback? onOpenRide;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F1E4),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      dayName.substring(0, 3).toUpperCase(),
                      style: const TextStyle(
                        color: _green,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${date.day}',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 20,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        dayName,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_monthName(date.month)} ${date.day}',
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (isToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F1E4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Today',
                    style: TextStyle(
                      color: _green,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _ScheduleLeg(
            time: '06:10',
            label: 'School drop-off',
            route: '$originType · $origin → $destinationType · $destination',
            status: morningStatus,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 47, top: 12, bottom: 12),
            child: Container(height: 1, color: const Color(0xFFDCE8DD)),
          ),
          _ScheduleLeg(
            time: '14:30',
            label: 'Return ride',
            route: '$destinationType · $destination → $originType · $origin',
            status: returnStatus,
          ),
          if (onOpenRide != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOpenRide,
                icon: const Icon(Icons.directions_bus_outlined, size: 18),
                label: const Text('Review today’s ride'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _green,
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: Color(0xFF9ABD9D)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleLeg extends StatelessWidget {
  const _ScheduleLeg({
    required this.time,
    required this.label,
    required this.route,
    required this.status,
  });

  final String time;
  final String label;
  final String route;
  final String status;

  @override
  Widget build(BuildContext context) {
    final statusText = switch (status) {
      'Pickup Confirmed' => 'Confirmed',
      'Ride Skipped' => 'Skipped',
      'Awaiting confirmation' => 'Needs confirmation',
      _ => status,
    };
    return Semantics(
      container: true,
      label: '$label at $time, $route, $statusText',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F7F1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.directions_bus_outlined,
              color: _green,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  route,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  style: TextStyle(
                    color: status == 'Pickup Confirmed' ? _green : _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

String _monthName(int month) => const [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
][month - 1];

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.firstName, required this.onProfile});

  final String firstName;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/MySkoller Green Commute Banner.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => const Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _HeaderArtworkPainter()),
                Positioned(
                  top: 37,
                  right: 3,
                  width: 154,
                  height: 92,
                  child: CustomPaint(painter: _VanPainter()),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            top: 31,
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Good Morning,',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 18,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$firstName!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _green,
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onProfile != null)
            Positioned(
              right: 18,
              top: 22,
              child: IconButton.filledTonal(
                tooltip: 'Edit profile',
                onPressed: onProfile,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.88),
                  foregroundColor: _green,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.person_outline),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.fullName,
    required this.photo,
    required this.isComplete,
    required this.missingDetails,
    required this.onPressed,
  });

  final String fullName;
  final Uint8List? photo;
  final bool isComplete;
  final String missingDetails;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final displayName = fullName.trim().isEmpty
        ? 'Add your full name'
        : fullName;
    return _GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Semantics(
            image: true,
            label: photo == null ? 'Profile placeholder' : 'Profile photo',
            excludeSemantics: true,
            child: CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFFDDEEDF),
              backgroundImage: photo == null ? null : MemoryImage(photo!),
              child: photo == null
                  ? const Icon(Icons.person_outline, color: _green, size: 28)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 2,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Row(
                    key: ValueKey(isComplete),
                    children: [
                      Icon(
                        isComplete
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        color: isComplete ? _green : const Color(0xFF80530D),
                        size: 17,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          isComplete
                              ? 'Profile complete'
                              : 'Profile incomplete · Missing $missingDetails',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isComplete
                                ? _green
                                : const Color(0xFF70480A),
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: isComplete ? 'Edit profile' : 'Complete profile',
            onPressed: onPressed,
            color: _green,
            icon: const Icon(Icons.edit_outlined, size: 19),
          ),
        ],
      ),
    );
  }
}

class _ProfileData {
  const _ProfileData({
    required this.fullName,
    required this.address,
    required this.phoneNumber,
    required this.email,
    required this.photo,
  });

  final String fullName;
  final String address;
  final String phoneNumber;
  final String email;
  final Uint8List? photo;
}

class _EditProfilePage extends StatefulWidget {
  const _EditProfilePage({
    required this.fullName,
    required this.address,
    required this.phoneNumber,
    required this.email,
    required this.photo,
  });

  final String fullName;
  final String address;
  final String phoneNumber;
  final String email;
  final Uint8List? photo;

  @override
  State<_EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<_EditProfilePage> {
  late final _fullNameController = TextEditingController(text: widget.fullName);
  late final _addressController = TextEditingController(text: widget.address);
  late final _phoneNumberController = TextEditingController(
    text: widget.phoneNumber,
  );
  late final _emailController = TextEditingController(text: widget.email);
  Uint8List? _photo;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    _photo = widget.photo;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _addressController.dispose();
    _phoneNumberController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _selectPhoto() async {
    final photo = await _pickProfilePhoto(context);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  void _save() {
    final fullName = _fullNameController.text.trim();
    final nameParts = fullName.split(RegExp(r'\s+'));
    if (fullName.isEmpty || nameParts.length < 2) {
      setState(() => _validationMessage = 'Enter your full name.');
      return;
    }

    final address = _addressController.text.trim();
    if (address.isEmpty) {
      setState(() => _validationMessage = 'Enter your home address.');
      return;
    }

    final phoneNumber = _phoneNumberController.text.trim();
    if (phoneNumber.replaceAll(RegExp(r'\D'), '').length < 7) {
      setState(() => _validationMessage = 'Enter a valid phone number.');
      return;
    }

    final email = _emailController.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _validationMessage = 'Enter a valid email address.');
      return;
    }

    Navigator.of(context).pop(
      _ProfileData(
        fullName: fullName,
        address: address,
        phoneNumber: phoneNumber,
        email: email,
        photo: _photo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF5EF),
      appBar: AppBar(
        title: const Text('Edit profile'),
        backgroundColor: const Color(0xFFEAF4EC),
        surfaceTintColor: Colors.transparent,
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF4EC), Color(0xFFF8FBF8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your profile',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Add your details so your driver can identify and reach you.',
                  style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 20),
                _GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: const Color(0xFFDDEEDF),
                              backgroundImage: _photo == null
                                  ? null
                                  : MemoryImage(_photo!),
                              child: _photo == null
                                  ? const Icon(
                                      Icons.person_outline,
                                      color: _green,
                                      size: 42,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _selectPhoto,
                              icon: const Icon(
                                Icons.add_a_photo_outlined,
                                size: 17,
                              ),
                              label: Text(
                                _photo == null
                                    ? 'Add profile picture (optional)'
                                    : 'Change profile picture',
                              ),
                            ),
                            if (_photo != null)
                              TextButton(
                                onPressed: () => setState(() => _photo = null),
                                child: const Text('Remove picture'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _fullNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        onChanged: (_) =>
                            setState(() => _validationMessage = null),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _addressController,
                        textCapitalization: TextCapitalization.words,
                        minLines: 1,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Home address',
                          prefixIcon: Icon(Icons.location_on_outlined),
                          alignLabelWithHint: true,
                        ),
                        onChanged: (_) =>
                            setState(() => _validationMessage = null),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Contact information',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneNumberController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone number',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        onChanged: (_) =>
                            setState(() => _validationMessage = null),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        onChanged: (_) =>
                            setState(() => _validationMessage = null),
                      ),
                      if (_validationMessage case final message?)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            message,
                            style: const TextStyle(
                              color: Color(0xFFB3261E),
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check),
                    label: const Text('Save profile'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
    required this.onSkip,
    required this.onConfirm,
  });

  final String rideStatus;
  final VoidCallback onSkip;
  final VoidCallback onConfirm;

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
          _RideActions(onSkip: onSkip, onConfirm: onConfirm),
          const SizedBox(height: 14),
          _DriverStatus(rideStatus: rideStatus),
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

class DriverMessagingPage extends StatefulWidget {
  const DriverMessagingPage({super.key});

  @override
  State<DriverMessagingPage> createState() => _DriverMessagingPageState();
}

class _DriverMessagingPageState extends State<DriverMessagingPage> {
  final _messageController = TextEditingController();
  final _messages = <_ChatMessage>[
    const _ChatMessage(
      text: 'Hi Thami, I’m on my way. I’ll be there by 6:30 AM.',
      isMine: false,
    ),
    const _ChatMessage(text: 'Thanks, I’ll be ready.', isMine: true),
  ];
  Uint8List? _pendingPhoto;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _choosePhoto() async {
    final photo = await _pickProfilePhoto(context);
    if (photo != null && mounted) setState(() => _pendingPhoto = photo);
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    final photo = _pendingPhoto;
    if (text.isEmpty && photo == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _messages.add(
        _ChatMessage(
          text: text.isEmpty ? null : text,
          photo: photo,
          isMine: true,
        ),
      );
      _pendingPhoto = null;
      _messageController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: Color(0xFFE5F3E2),
              child: Text(
                'DM',
                style: TextStyle(
                  color: _green,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'David Makhubela',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Your driver',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Call driver',
            onPressed: () => _showMessage('Calling David Makhubela…'),
            style: IconButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.call_rounded, size: 20),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                itemCount: _messages.length,
                itemBuilder: (context, index) => _MessageBubble(
                  message: _messages[_messages.length - 1 - index],
                ),
              ),
            ),
            _MessageComposer(
              controller: _messageController,
              pendingPhoto: _pendingPhoto,
              onChoosePhoto: _choosePhoto,
              onRemovePhoto: () => setState(() => _pendingPhoto = null),
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({this.text, this.photo, required this.isMine});

  final String? text;
  final Uint8List? photo;
  final bool isMine;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final alignment = message.isMine
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;
    return Align(
      alignment: message.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: message.isMine ? const Color(0xFFE5F4E2) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(message.isMine ? 18 : 5),
            bottomRight: Radius.circular(message.isMine ? 5 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: alignment,
          children: [
            if (message.photo case final photo?)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  photo,
                  width: 220,
                  height: 180,
                  fit: BoxFit.cover,
                  semanticLabel: 'Photo message',
                ),
              ),
            if (message.text case final text?)
              Padding(
                padding: EdgeInsets.only(top: message.photo == null ? 0 : 8),
                child: Text(
                  text,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.pendingPhoto,
    required this.onChoosePhoto,
    required this.onRemovePhoto,
    required this.onSend,
  });

  final TextEditingController controller;
  final Uint8List? pendingPhoto;
  final VoidCallback onChoosePhoto;
  final VoidCallback onRemovePhoto;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE7EAE7))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pendingPhoto case final photo?)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      photo,
                      width: 72,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: -7,
                    right: -7,
                    child: IconButton(
                      tooltip: 'Remove photo',
                      onPressed: onRemovePhoto,
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        backgroundColor: _ink,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              IconButton(
                tooltip: 'Add a photo',
                onPressed: onChoosePhoto,
                color: _green,
                icon: const Icon(Icons.camera_alt_outlined),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Message your driver',
                    filled: true,
                    fillColor: const Color(0xFFF3F5F3),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => onSend(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Send message',
                onPressed: onSend,
                style: IconButton.styleFrom(backgroundColor: _green),
                icon: const Icon(Icons.send_rounded, size: 19),
              ),
            ],
          ),
        ],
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
  const _GlassCard({
    required this.child,
    this.padding = EdgeInsets.zero,
  }) : height = null;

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

class _HeaderArtworkPainter extends CustomPainter {
  const _HeaderArtworkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFE7F8E8), Color(0xFFC9EDC8)],
        begin: Alignment.centerLeft,
        end: Alignment.topRight,
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final skylinePaint = Paint()..color = const Color(0xFF9ED3B4);
    final skyline = <Rect>[
      Rect.fromLTWH(size.width * .58, 53, 14, 38),
      Rect.fromLTWH(size.width * .63, 43, 19, 50),
      Rect.fromLTWH(size.width * .69, 58, 14, 33),
      Rect.fromLTWH(size.width * .74, 34, 18, 58),
      Rect.fromLTWH(size.width * .80, 52, 15, 41),
      Rect.fromLTWH(size.width * .85, 44, 19, 48),
    ];
    for (final building in skyline) {
      canvas.drawRect(building, skylinePaint);
      final windowPaint = Paint()..color = const Color(0xFFC7E9D1);
      for (var y = building.top + 6; y < building.bottom - 3; y += 9) {
        canvas.drawRect(Rect.fromLTWH(building.left + 4, y, 3, 4), windowPaint);
        if (building.width > 16) {
          canvas.drawRect(
            Rect.fromLTWH(building.left + 11, y, 3, 4),
            windowPaint,
          );
        }
      }
    }

    final towerPaint = Paint()..color = const Color(0xFF69B981);
    canvas.drawRect(Rect.fromLTWH(size.width * .76, 19, 3, 74), towerPaint);
    canvas.drawCircle(Offset(size.width * .76 + 1.5, 18), 2.5, towerPaint);

    final hillPaint = Paint()..color = const Color(0xFF6AC34C);
    final hill = Path()
      ..moveTo(size.width * .43, 101)
      ..quadraticBezierTo(size.width * .71, 74, size.width, 95)
      ..lineTo(size.width, 122)
      ..lineTo(size.width * .39, 122)
      ..close();
    canvas.drawPath(hill, hillPaint);

    final treePaint = Paint()..color = const Color(0xFF39A72B);
    for (var i = 0; i < 11; i++) {
      final x = size.width * .86 + (i % 4) * 13.0;
      final y = 44.0 + (i ~/ 4) * 16;
      canvas.drawCircle(Offset(x, y), 13 - (i % 3) * 2.0, treePaint);
    }

    final farWave = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    final wave = Path()
      ..moveTo(0, 108)
      ..quadraticBezierTo(size.width * .38, 91, size.width * .65, 118)
      ..quadraticBezierTo(size.width * .84, 134, size.width, 111);
    canvas.drawPath(wave, farWave);
    final greenWave = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawPath(wave, greenWave);
  }

  @override
  bool shouldRepaint(covariant _HeaderArtworkPainter oldDelegate) => false;
}

class _VanPainter extends CustomPainter {
  const _VanPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 154;
    canvas.save();
    canvas.scale(scale);

    final shadow = Paint()..color = const Color(0x33000000);
    canvas.drawOval(Rect.fromLTWH(12, 72, 131, 12), shadow);

    final bodyPaint = Paint()..color = const Color(0xFFF9FBF9);
    final body = Path()
      ..moveTo(12, 56)
      ..lineTo(21, 37)
      ..quadraticBezierTo(26, 30, 43, 29)
      ..lineTo(105, 28)
      ..quadraticBezierTo(121, 30, 133, 43)
      ..lineTo(144, 56)
      ..lineTo(144, 68)
      ..quadraticBezierTo(140, 74, 131, 74)
      ..lineTo(25, 74)
      ..quadraticBezierTo(14, 73, 12, 67)
      ..close();
    canvas.drawPath(body, bodyPaint);
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xFF3B4645)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final glassPaint = Paint()..color = const Color(0xFF637978);
    final windshield = Path()
      ..moveTo(98, 33)
      ..quadraticBezierTo(115, 34, 127, 48)
      ..lineTo(99, 48)
      ..close();
    canvas.drawPath(windshield, glassPaint);
    final sideWindow = Path()
      ..moveTo(56, 34)
      ..lineTo(91, 33)
      ..lineTo(95, 48)
      ..lineTo(50, 48)
      ..close();
    canvas.drawPath(sideWindow, glassPaint);
    canvas.drawLine(
      const Offset(48, 34),
      const Offset(44, 49),
      Paint()
        ..color = const Color(0xFF525D5C)
        ..strokeWidth = 1.3,
    );
    canvas.drawLine(
      const Offset(98, 33),
      const Offset(99, 68),
      Paint()
        ..color = const Color(0xFF697372)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      const Offset(52, 52),
      const Offset(134, 52),
      Paint()
        ..color = _lightGreen
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      const Offset(106, 57),
      const Offset(137, 57),
      Paint()
        ..color = const Color(0xFFBCC7C4)
        ..strokeWidth = 1,
    );
    canvas.drawRect(
      const Rect.fromLTWH(9, 55, 5, 8),
      Paint()..color = const Color(0xFFDB493B),
    );
    canvas.drawRect(
      const Rect.fromLTWH(141, 54, 4, 8),
      Paint()..color = const Color(0xFFFFD75E),
    );

    final wheelPaint = Paint()..color = const Color(0xFF202424);
    final hubPaint = Paint()..color = const Color(0xFFCFD4D2);
    for (final x in [39.0, 119.0]) {
      canvas.drawCircle(Offset(x, 70), 11, wheelPaint);
      canvas.drawCircle(Offset(x, 70), 5, hubPaint);
    }

    final logo = TextPainter(
      text: const TextSpan(
        text: 'MySkoller',
        style: TextStyle(
          color: _green,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          fontStyle: FontStyle.italic,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    logo.paint(canvas, const Offset(103, 60));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VanPainter oldDelegate) => false;
}
