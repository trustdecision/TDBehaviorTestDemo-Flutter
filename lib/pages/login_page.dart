import 'package:flutter/material.dart';

import '../sdk_client.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'face_ready_page.dart';
import 'performance_lab_page.dart';
import 'register_page.dart';
import 'ticket_rush_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _account = TextEditingController();
  final _password = TextEditingController();
  bool _agreed = false;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  void _open(Widget page, String name) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => page,
      settings: RouteSettings(name: name),
    ),
  );

  Future<void> _login() async {
    final error = validateCredentials(_account.text, _password.text, _agreed);
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await showRiskResult(
      context,
      'Login successful · Risk result',
      SdkClient.instance.collectAndQuery,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                const BrandHeader(),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Welcome back',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Sign in to securely continue',
                        style: TextStyle(color: DemoColors.muted),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        key: const Key('login_account'),
                        controller: _account,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Account',
                          hintText: 'Enter your account',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('login_password'),
                        controller: _password,
                        autofillHints: const [AutofillHints.password],
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _login(),
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          hintText: 'Enter your password',
                        ),
                      ),
                      PrivacyAgreement(
                        agreed: _agreed,
                        onChanged: (value) => setState(() => _agreed = value),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () =>
                              _open(const RegisterPage(), '/register'),
                          child: const Text('Register'),
                        ),
                      ),
                      PrimaryButton(label: 'Log in', onPressed: _login),
                      const SizedBox(height: 12),
                      SecondaryButton(
                        label: 'Ticket Rush Scene',
                        onPressed: () =>
                            _open(const TicketRushPage(), '/ticket-rush'),
                      ),
                      const SizedBox(height: 10),
                      SecondaryButton(
                        label: 'Face Recognition Scene',
                        onPressed: () =>
                            _open(const FaceReadyPage(), '/face-ready'),
                      ),
                      const SizedBox(height: 10),
                      SecondaryButton(
                        label: 'Performance Lab',
                        onPressed: () => _open(
                          const PerformanceLabPage(),
                          '/performance-lab',
                        ),
                      ),
                    ],
                  ),
                ),
                const SdkStatus(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
