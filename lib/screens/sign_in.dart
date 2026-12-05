import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message ?? error.code)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showPasswordResetDialog() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _PasswordResetDialog(
        initialEmail: _email.text.trim(),
      ),
    );
    if (email == null || !mounted) return;

    setState(() => _busy = true);
    String? errorMessage;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'invalid-email') {
        errorMessage = 'Enter a valid email address.';
      } else if (error.code != 'user-not-found') {
        errorMessage = error.message ?? error.code;
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          errorMessage ??
              'If an account uses that email, reset instructions have been sent.',
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Pantry sign in')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => FirebaseAuth.instance
                          .signInWithEmailAndPassword(
                            email: _email.text.trim(),
                            password: _password.text,
                          )
                          .then<void>((_) {}),
                    ),
              child: const Text('Sign in'),
            ),
            TextButton(
              onPressed: _busy ? null : _showPasswordResetDialog,
              child: const Text('Forgot password?'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => FirebaseAuth.instance
                          .createUserWithEmailAndPassword(
                            email: _email.text.trim(),
                            password: _password.text,
                          )
                          .then<void>((_) {}),
                    ),
              child: const Text('Create account'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  late final TextEditingController _email;
  bool _showRequiredError = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _showRequiredError = true);
      return;
    }
    Navigator.of(context).pop(email);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset password'),
      content: TextField(
        controller: _email,
        autofocus: true,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _submit(),
        onChanged: (value) {
          if (_showRequiredError && value.trim().isNotEmpty) {
            setState(() => _showRequiredError = false);
          }
        },
        decoration: InputDecoration(
          labelText: 'Email',
          hintText: 'name@example.com',
          errorText: _showRequiredError ? 'Email is required.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Reset password'),
        ),
      ],
    );
  }
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}