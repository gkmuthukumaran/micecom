import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phoneController = TextEditingController(text: '+91');
  final codeController = TextEditingController();

  String _verificationId = '';
  bool _codeSent = false;
  bool _loading = false;
  DateTime? _lastRequestTime;

  Future<void> _sendOtp() async {
    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      _show('Enter phone number');
      return;
    }

    if (_lastRequestTime != null &&
        DateTime.now().difference(_lastRequestTime!) < const Duration(seconds: 60)) {
      _show('Please wait before requesting a new OTP');
      return;
    }
    _lastRequestTime = DateTime.now();

    setState(() => _loading = true);

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final userCredential =
                await FirebaseAuth.instance.signInWithCredential(credential);
            if (userCredential.user != null) {
              _show('Auto sign-in successful');
              _goToHome(); // Navigate to home
            }
          } catch (e) {
            _show('Auto sign-in failed: $e');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          String msg;
          switch (e.code) {
            case 'invalid-phone-number':
              msg = 'Invalid phone number format.';
              break;
            case 'quota-exceeded':
              msg = 'SMS quota exceeded for this project. Try again later.';
              break;
            case 'too-many-requests':
              msg = 'Too many OTP requests. Please wait and try again.';
              break;
            case 'app-not-authorized':
              msg = 'App not authorized. Check SHA1 & google-services.json.';
              break;
            default:
              msg = 'Verification failed: ${e.message}';
          }
          _show(msg);
          setState(() => _loading = false);
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _codeSent = true;
            _loading = false;
          });
          _show('OTP sent to $phone');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      _show('Unexpected error: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    final smsCode = codeController.text.trim();
    if (smsCode.isEmpty) {
      _show('Enter OTP code');
      return;
    }

    if (_verificationId.isEmpty) {
      _show('No verification ID. Request OTP again.');
      return;
    }

    setState(() => _loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: smsCode,
      );
      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      if (userCredential.user != null) {
        _show('Signed in successfully');
        _goToHome(); // Navigate to home
      } else {
        _show('Sign in failed. Try again.');
      }
    } on FirebaseAuthException catch (e) {
      String msg;
      switch (e.code) {
        case 'session-expired':
          msg = 'OTP expired. Please request a new one.';
          break;
        case 'invalid-verification-code':
          msg = 'Invalid OTP entered.';
          break;
        default:
          msg = 'Sign in failed: ${e.message}';
      }
      _show(msg);
    } catch (e) {
      _show('Unexpected error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _goToHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/home');
    // Make sure you've set up named route for '/home' in main.dart MaterialApp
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
                labelText: 'Phone number (+91XXXXXXXXXX)',
              ),
            ),
            const SizedBox(height: 12),
            if (!_codeSent)
              ElevatedButton(
                onPressed: _loading ? null : _sendOtp,
                child: _loading
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send OTP'),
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
                child: _loading
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Verify & Login'),
              ),
              TextButton(
                onPressed: _loading ? null : () => setState(() => _codeSent = false),
                child: const Text('Change phone number'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}




// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});

//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen> {
//   final phoneController = TextEditingController(text: '+91'); // default country code
//   final codeController = TextEditingController();

//   String _verificationId = '';
//   bool _codeSent = false;
//   bool _loading = false;

//   DateTime? _lastRequestTime; // prevent spamming

//   Future<void> _sendOtp() async {
//     final phone = phoneController.text.trim();
//     if (phone.isEmpty) {
//       _show('Enter phone number');
//       return;
//     }

//     // prevent too frequent requests
//     if (_lastRequestTime != null &&
//         DateTime.now().difference(_lastRequestTime!) < const Duration(seconds: 60)) {
//       _show('Please wait before requesting a new OTP');
//       return;
//     }
//     _lastRequestTime = DateTime.now();

//     setState(() => _loading = true);

//     try {
//       await FirebaseAuth.instance.verifyPhoneNumber(
//         phoneNumber: phone,
//         timeout: const Duration(seconds: 60),
//         verificationCompleted: (PhoneAuthCredential credential) async {
//           try {
//             await FirebaseAuth.instance.signInWithCredential(credential);
//             _show('Auto sign-in successful');
//           } catch (e) {
//             _show('Auto sign-in failed: $e');
//           }
//         },
//         verificationFailed: (FirebaseAuthException e) {
//           String msg;
//           switch (e.code) {
//             case 'invalid-phone-number':
//               msg = 'Invalid phone number format.';
//               break;
//             case 'quota-exceeded':
//               msg = 'SMS quota exceeded for this project. Try again later.';
//               break;
//             case 'too-many-requests':
//               msg = 'Too many OTP requests. Please wait and try again.';
//               break;
//             case 'app-not-authorized':
//               msg = 'App not authorized. Check SHA1/Google Services setup.';
//               break;
//             default:
//               msg = 'Verification failed: ${e.message}';
//           }
//           _show(msg);
//           setState(() => _loading = false);
//         },
//         codeSent: (String verificationId, int? resendToken) {
//           setState(() {
//             _verificationId = verificationId;
//             _codeSent = true;
//             _loading = false;
//           });
//           _show('OTP sent to $phone');
//         },
//         codeAutoRetrievalTimeout: (String verificationId) {
//           _verificationId = verificationId;
//         },
//       );
//     } catch (e) {
//       _show('Unexpected error: $e');
//       setState(() => _loading = false);
//     }
//   }

//   // Future<void> _verifyOtp() async {
//   //   final smsCode = codeController.text.trim();
//   //   if (smsCode.isEmpty) {
//   //     _show('Enter OTP code');
//   //     return;
//   //   }
//   //   setState(() => _loading = true);

//   //   try {
//   //     final credential = PhoneAuthProvider.credential(
//   //       verificationId: _verificationId,
//   //       smsCode: smsCode,
//   //     );
//   //     await FirebaseAuth.instance.signInWithCredential(credential);
//   //     _show('Signed in successfully');
//   //   } on FirebaseAuthException catch (e) {
//   //     String msg;
//   //     switch (e.code) {
//   //       case 'session-expired':
//   //         msg = 'OTP expired. Please request a new one.';
//   //         break;
//   //       case 'invalid-verification-code':
//   //         msg = 'Invalid OTP entered.';
//   //         break;
//   //       default:
//   //         msg = 'Sign in failed: ${e.message}';
//   //     }
//   //     _show(msg);
//   //   } catch (e) {
//   //     _show('Unexpected error: $e');
//   //   } finally {
//   //     setState(() => _loading = false);
//   //   }
//   // }

// /////--------------

//   Future<void> _verifyOtp() async {
//   final smsCode = codeController.text.trim();
//   if (smsCode.isEmpty) {
//     _show('Enter OTP code');
//     return;
//   }

//   if (_verificationId.isEmpty) {
//     _show('No verification ID found. Please request a new OTP.');
//     return;
//   }

//   setState(() => _loading = true);

//   try {
//     final credential = PhoneAuthProvider.credential(
//       verificationId: _verificationId,
//       smsCode: smsCode,
//     );
//     await FirebaseAuth.instance.signInWithCredential(credential);
//     _show('Signed in successfully');
//   } on FirebaseAuthException catch (e) {
//     String msg;
//     switch (e.code) {
//       case 'session-expired':
//         msg = 'OTP expired. Please request a new one.';
//         break;
//       case 'invalid-verification-code':
//         msg = 'Invalid OTP entered.';
//         break;
//       default:
//         msg = 'Sign in failed: ${e.message}';
//     }
//     _show(msg);
//   } catch (e) {
//     _show('Unexpected error: $e');
//   } finally {
//     setState(() => _loading = false);
//   }
// }
// ///"verification failed: This request is missing a valid app identifier, meaning that play integrity checks, and recaptcha checks were unsuccessful. Please try again, or check the logcat for more details."
// ///-------------------------

//   void _show(String message) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
//   }

//   @override
//   void dispose() {
//     phoneController.dispose();
//     codeController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Login - Phone OTP')),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             TextField(
//               controller: phoneController,
//               keyboardType: TextInputType.phone,
//               decoration: const InputDecoration(
//                 labelText: 'Phone number (+91XXXXXXXXXX)',
//               ),
//             ),
//             const SizedBox(height: 12),
//             if (!_codeSent)
//               ElevatedButton(
//                 onPressed: _loading ? null : _sendOtp,
//                 child: _loading
//                     ? const SizedBox(
//                         height: 16,
//                         width: 16,
//                         child: CircularProgressIndicator(strokeWidth: 2),
//                       )
//                     : const Text('Send OTP'),
//               ),
//             if (_codeSent) ...[
//               TextField(
//                 controller: codeController,
//                 keyboardType: TextInputType.number,
//                 decoration: const InputDecoration(labelText: 'Enter OTP'),
//               ),
//               const SizedBox(height: 12),
//               ElevatedButton(
//                 onPressed: _loading ? null : _verifyOtp,
//                 child: _loading
//                     ? const SizedBox(
//                         height: 16,
//                         width: 16,
//                         child: CircularProgressIndicator(strokeWidth: 2),
//                       )
//                     : const Text('Verify & Login'),
//               ),
//               TextButton(
//                 onPressed: _loading ? null : () => setState(() => _codeSent = false),
//                 child: const Text('Change phone number'),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }
// }
