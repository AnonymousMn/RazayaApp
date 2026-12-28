part of 'main.dart';

class _LoginPage extends StatefulWidget {
  const _LoginPage({required this.onContinue});

  final VoidCallback onContinue;

  @override
  State<_LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<_LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegistering = true;
  bool _obscurePassword = true;
  String? _busyAction;
  String? _validationMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (_busyAction != null) return;
    final email = _emailController.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _validationMessage = 'Enter a valid email address.');
      return;
    }

    if (_passwordController.text.length < 8) {
      setState(
        () => _validationMessage = 'Password must be at least 8 characters.',
      );
      return;
    }

    await _previewAuthAction('email');
  }

  Future<void> _previewAuthAction(String provider) async {
    if (_busyAction != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busyAction = provider);
    await Future<void>.delayed(_previewActionDelay);
    if (!mounted) return;

    setState(() => _busyAction = null);
    final action = _isRegistering ? 'registration' : 'sign-in';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Preview only: $provider $action is not connected to an auth provider.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _busyAction != null;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F4),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF4EC), Color(0xFFF8FBF8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: const BoxDecoration(
                          color: Color(0xFFDDEEDF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: _green,
                          size: 34,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Welcome to MySkoller',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Sign in or create an account with email, Google / Gmail, or Apple ID.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF2EA),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.cloud_off_outlined,
                            color: _green,
                            size: 19,
                          ),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Preview mode: authentication is not connected, so no account will be created.',
                              style: TextStyle(
                                color: _muted,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: true,
                          label: Text('Create account'),
                        ),
                        ButtonSegment<bool>(
                          value: false,
                          label: Text('Sign in'),
                        ),
                      ],
                      selected: {_isRegistering},
                      showSelectedIcon: false,
                      onSelectionChanged: isBusy
                          ? null
                          : (selection) => setState(
                              () => _isRegistering = selection.first,
                            ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _emailController,
                      enabled: !isBusy,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Email address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      onChanged: (_) =>
                          setState(() => _validationMessage = null),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      enabled: !isBusy,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText: 'Use at least 8 characters',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                          onPressed: isBusy
                              ? null
                              : () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      onChanged: (_) =>
                          setState(() => _validationMessage = null),
                      onSubmitted: (_) => _submitEmail(),
                    ),
                    if (_validationMessage case final message?)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          message,
                          style: const TextStyle(
                            color: Color(0xFFB3261E),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const ValueKey('login-email-submit'),
                      onPressed: isBusy ? null : _submitEmail,
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: _busyAction == 'email'
                          ? _LoadingLabel(
                              label: _isRegistering
                                  ? 'Creating preview account…'
                                  : 'Signing in…',
                              indicatorColor: Colors.white,
                            )
                          : Text(
                              _isRegistering
                                  ? 'Create account with email'
                                  : 'Sign in with email',
                            ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'or continue with',
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('login-google'),
                      onPressed: isBusy
                          ? null
                          : () => _previewAuthAction('Google'),
                      icon: _busyAction == 'Google'
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.account_circle_outlined),
                      label: Text(
                        _busyAction == 'Google'
                            ? 'Connecting…'
                            : _isRegistering
                            ? 'Sign up with Google / Gmail'
                            : 'Continue with Google / Gmail',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ink,
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey('login-apple'),
                      onPressed: isBusy
                          ? null
                          : () => _previewAuthAction('Apple ID'),
                      icon: _busyAction == 'Apple ID'
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.phone_iphone_outlined),
                      label: Text(
                        _busyAction == 'Apple ID'
                            ? 'Connecting…'
                            : _isRegistering
                            ? 'Sign up with Apple ID'
                            : 'Continue with Apple ID',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ink,
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextButton.icon(
                      onPressed: isBusy ? null : widget.onContinue,
                      icon: const Icon(Icons.explore_outlined),
                      label: const Text('Explore the app preview'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
