part of 'main.dart';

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
