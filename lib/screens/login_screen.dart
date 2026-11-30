import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _auth = AuthService();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _pass = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      _err = e.message ?? e.code;
    } catch (e) {
      _err = e.toString();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kNavy, kBlue]),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.flight_takeoff, size: 72, color: Colors.white),
                  const SizedBox(height: 10),
                  const Text('Tayari Crew', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Keeping Kenya Airways crew one step ahead of delays',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        FilledButton.icon(
                          onPressed: _busy ? null : () => _run(_auth.signInWithGoogle),
                          icon: const Icon(Icons.account_circle),
                          label: const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Continue with Google')),
                        ),
                        const SizedBox(height: 16),
                        const Row(children: [
                          Expanded(child: Divider()),
                          Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('or email')),
                          Expanded(child: Divider()),
                        ]),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _pass,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Password (6+ characters)', border: OutlineInputBorder()),
                        ),
                        if (_err != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(_err!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                          ),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy ? null : () => _run(() => _auth.signInWithEmail(_email.text, _pass.text)),
                              child: const Text('Sign in'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy ? null : () => _run(() => _auth.registerWithEmail(_email.text, _pass.text)),
                              child: const Text('Create account'),
                            ),
                          ),
                        ]),
                        if (_busy) const Padding(padding: EdgeInsets.only(top: 14), child: LinearProgressIndicator()),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
