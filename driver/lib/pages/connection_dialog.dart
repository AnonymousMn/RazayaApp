import 'package:material_ui/material_ui.dart';

import '../driver_utils.dart';
import '../operations.dart';

class ConnectionDialog extends StatefulWidget {
  const ConnectionDialog({super.key});

  @override
  State<ConnectionDialog> createState() => _ConnectionDialogState();
}

class _ConnectionDialogState extends State<ConnectionDialog> {
  final url = TextEditingController(text: 'http://localhost:8080');
  final email = TextEditingController();
  final password = TextEditingController();
  String? error;
  String? providerNotice;
  bool busy = false;

  @override
  void dispose() {
    url.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final base = url.text.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(base);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        email.text.trim().isEmpty ||
        password.text.isEmpty) {
      setState(() => error = 'Enter a server URL, email and password.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
      providerNotice = null;
    });
    try {
      final result = await ApiOperations(base, '').request('/login', {
        'email': email.text.trim(),
        'password': password.text,
      });
      if (mounted) {
        Navigator.pop(context, (url: base, token: result['token'].toString()));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = cleanError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Sign in'),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: url,
              decoration: const InputDecoration(labelText: 'Server URL'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Driver email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('OR'),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => setState(
                () => providerNotice = 'Google sign-in is not configured yet. Use email and password for now.',
              ),
              icon: const Icon(Icons.account_circle_outlined),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => setState(
                () => providerNotice = 'Apple ID sign-in is not configured yet. Use email and password for now.',
              ),
              icon: const Icon(Icons.phone_iphone_outlined),
              label: const Text('Continue with Apple'),
            ),
            if (providerNotice != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  providerNotice!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: busy ? null : login,
        child: Text(busy ? 'Connecting…' : 'Sign in'),
      ),
    ],
  );
}
