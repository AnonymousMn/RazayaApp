import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

const _green = Color(0xFF087D0B);
const _lightGreen = Color(0xFF4CAF27);
const _ink = Color(0xFF101010);
const _muted = Color(0xFF777777);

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
        colorScheme: ColorScheme.fromSeed(seedColor: _green),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
        fontFamily: 'Roboto',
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
  String _rideStatus = 'Pickup Status';
  String _fullName = 'Thami';
  String _address = '';
  String _phoneNumber = '';
  String _email = '';
  Uint8List? _profilePhoto;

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
      _phoneNumber = profile.phoneNumber;
      _email = profile.email;
      _profilePhoto = profile.photo;
    });
  }

  Future<void> _editRoute() async {
    final originController = TextEditingController(text: _origin);
    final destinationController = TextEditingController(text: _destination);
    final updatedRoute = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit your route'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: originController,
              decoration: const InputDecoration(labelText: 'Pickup location'),
            ),
            TextField(
              controller: destinationController,
              decoration: const InputDecoration(labelText: 'Destination'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, [
              originController.text.trim(),
              destinationController.text.trim(),
            ]),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (updatedRoute != null &&
        updatedRoute.length == 2 &&
        updatedRoute.every((place) => place.isNotEmpty)) {
      setState(() {
        _origin = updatedRoute[0];
        _destination = updatedRoute[1];
      });
    }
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
          child: SingleChildScrollView(
            child: Column(
              children: [
                _WelcomeHeader(firstName: _firstName),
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
                      const SizedBox(height: 18),
                      _RouteCard(
                        origin: _origin,
                        destination: _destination,
                        onEdit: _editRoute,
                      ),
                      const SizedBox(height: 18),
                      _ArrivalWidget(
                        origin: _origin,
                        destination: _destination,
                      ),
                      const SizedBox(height: 18),
                      _ConfirmRideCard(
                        rideStatus: _rideStatus,
                        onSkip: () {
                          setState(() => _rideStatus = 'Ride Skipped');
                          _showMessage('This ride has been skipped.');
                        },
                        onConfirm: () {
                          setState(() => _rideStatus = 'Pickup Confirmed');
                          _showMessage(
                            'Pickup confirmed. Your driver is ready.',
                          );
                        },
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: _ContactButton(
                              icon: Icons.call,
                              label: 'Call Driver',
                              onPressed: () =>
                                  _showMessage('Calling David Makhubela…'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ContactButton(
                              icon: Icons.chat_bubble_outline,
                              label: 'Message Driver',
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (context) =>
                                      const DriverMessagingPage(),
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
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.firstName});

  final String firstName;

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
            left: 32,
            top: 34,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good Morning,',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 20,
                    height: 1.15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                Text(
                  '$firstName!',
                  style: const TextStyle(
                    color: _green,
                    fontSize: 30,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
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
          CircleAvatar(
            radius: 25,
            backgroundColor: const Color(0xFFDDEEDF),
            backgroundImage: photo == null ? null : MemoryImage(photo!),
            child: photo == null
                ? const Icon(Icons.person_outline, color: _green, size: 28)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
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
                        color: isComplete ? _green : const Color(0xFF9A6410),
                        size: 15,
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
                                : const Color(0xFF80530D),
                            fontSize: 10,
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
    required this.onEdit,
  });

  final String origin;
  final String destination;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      height: 82,
      padding: const EdgeInsets.fromLTRB(20, 10, 18, 10),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Positioned(
                  top: 0,
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 31,
                    color: _ink,
                  ),
                ),
                Positioned(
                  bottom: 1,
                  left: 9,
                  child: Transform.rotate(
                    angle: -0.5,
                    child: const Icon(
                      Icons.near_me_outlined,
                      size: 22,
                      color: _ink,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 9,
                  right: 7,
                  child: Container(width: 21, height: 1, color: _ink),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR ROUTE',
                  style: TextStyle(fontSize: 9, letterSpacing: 0.3),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        origin,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.arrow_forward, size: 19),
                    ),
                    Flexible(
                      child: Text(
                        destination,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: onEdit,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 28),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              backgroundColor: const Color(0xFFF5F5F5),
              foregroundColor: _ink,
              textStyle: const TextStyle(fontSize: 9),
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
                        fontSize: 9,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      '4.2 km to finish',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 13,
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
                        fontSize: 18,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'ETA 6:30 AM',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 8,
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
                  style: const TextStyle(color: _muted, fontSize: 9),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                destination,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _green,
                  fontSize: 9,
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
      height: 228,
      padding: const EdgeInsets.fromLTRB(13, 14, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text(
              'Confirm Ride',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 21),
          _RideActions(onSkip: onSkip, onConfirm: onConfirm),
          const SizedBox(height: 20),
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
          label: 'Ride confirmation',
          value: _thumbFraction < 0.5
              ? 'Slide left to skip'
              : 'Slide right to confirm pickup',
          increasedValue: 'Slide farther right to confirm pickup',
          decreasedValue: 'Slide farther left to skip',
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
              height: 60,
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
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Text(
                                      'Skip this morning',
                                      style: TextStyle(
                                        color: _muted,
                                        fontSize: 8,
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
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        "I'll be ready",
                                        style: TextStyle(
                                          color: Color(0xFFD8F3D2),
                                          fontSize: 9,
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
        : _lightGreen;
    final statusIcon = isReady
        ? Icons.check
        : isNotReady
        ? Icons.close
        : Icons.schedule;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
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
                  backgroundColor: Color(0xFFD5E0E2),
                  child: Text('👨🏽', style: TextStyle(fontSize: 27)),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Driver: David Makhubela',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Arriving by 06:30 AM',
                  style: TextStyle(color: _muted, fontSize: 10),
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
                  style: TextStyle(color: _muted, fontSize: 11),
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
                        width: 26,
                        height: 26,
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
    return SizedBox(
      height: 36,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _ink,
          side: const BorderSide(color: _lightGreen, width: 1),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          minimumSize: Size.zero,
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({
    required this.child,
    this.height,
    this.padding = EdgeInsets.zero,
  });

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
