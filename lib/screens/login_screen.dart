import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phoneController = TextEditingController(text: '+91'); // adjust default country code if needed
  final codeController = TextEditingController();
  String _verificationId = '';
  bool _codeSent = false;
  bool _loading = false;

  Future<void> _sendOtp() async {
    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      _show('Enter phone number');
      return;
    }
    setState(() => _loading = true);

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phone,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto sign-in (Android only sometimes)
        try {
          await FirebaseAuth.instance.signInWithCredential(credential);
          _show('Auto-signed in');
        } catch (e) {
          _show('Auto sign in failed: $e');
        }
      },
      verificationFailed: (FirebaseAuthException e) {
        _show('Verification failed: ${e.message}');
        setState(() => _loading = false);
      },
      codeSent: (String verificationId, int? resendToken) {
        _show('OTP sent');
        setState(() {
          _verificationId = verificationId;
          _codeSent = true;
          _loading = false;
        });
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        // Auto retrieval timed out
        setState(() => _verificationId = verificationId);
      },
    );
  }

  Future<void> _verifyOtp() async {
    final smsCode = codeController.text.trim();
    if (smsCode.isEmpty) {
      _show('Enter OTP code');
      return;
    }
    setState(() => _loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
          verificationId: _verificationId, smsCode: smsCode);
      await FirebaseAuth.instance.signInWithCredential(credential);
      _show('Signed in successfully');
    } on FirebaseAuthException catch (e) {
      _show('Sign in failed: ${e.message}');
    } catch (e) {
      _show('Unexpected error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    phoneController.dispose();
    codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login - Phone OTP')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number (include country code, e.g. +919900966883)',
              ),
            ),
            const SizedBox(height: 12),
            if (!_codeSent)
              ElevatedButton(
                onPressed: _loading ? null : _sendOtp,
                child: _loading ? const CircularProgressIndicator() : const Text('Send OTP'),
              ),
            if (_codeSent) ...[
              TextField(
                controller: codeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Enter OTP'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loading ? null : _verifyOtp,
                child: _loading ? const CircularProgressIndicator() : const Text('Verify & Login'),
              ),
              TextButton(
                onPressed: _loading ? null : () => setState(() => _codeSent = false),
                child: const Text('Change phone number'),
              ),
            ],
            const SizedBox(height: 20),
            const Text(
              'Notes: For quick testing add a test phone number in Firebase Console (Auth → Phone → Test phone numbers).'
            )
          ],
        ),
      ),
    );
  }
}

