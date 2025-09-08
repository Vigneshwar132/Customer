import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'face_register_screen.dart';
import 'home_screen.dart';

class OTPScreen extends StatefulWidget {
  final String phoneNumber;
  const OTPScreen({required this.phoneNumber, super.key});

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  String otpValue = "";
  int resendSeconds = 30;
  Timer? _timer;

  String? _verificationId;
  bool _isVerifying = false;
  int _resendToken = 0;
  bool _codeSentHandled = false;
  final TextEditingController _otpController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _sendOTP();
    startTimer();
  }

  void startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendSeconds > 0) {
        setState(() => resendSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  String _formatPhoneNumber(String phone) {
    if (phone.startsWith('+91') && phone.length > 3) {
      return '+91 ${phone.substring(3)}';
    }
    return phone;
  }

  void _sendOTP() async {
    _codeSentHandled = false;
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: widget.phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (_) {},
      verificationFailed: (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Verification failed: ${e.message}")),
        );
      },
      codeSent: (String verificationId, int? resendToken) {
        if (!_codeSentHandled) {
          _codeSentHandled = true;
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken ?? 0;
            resendSeconds = 30;
            startTimer();
            otpValue = "";
            _otpController.clear();
          });
        }
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        setState(() {
          _verificationId = verificationId;
        });
      },
      forceResendingToken: _resendToken == 0 ? null : _resendToken,
    );
  }

  void _verifyOTP() async {
    if (_verificationId == null || otpValue.length != 6) return;

    setState(() => _isVerifying = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otpValue,
      );

      final userCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);
      final uid = userCredential.user!.uid;

      final userDocRef =
      FirebaseFirestore.instance.collection('users').doc(uid);
      final userDoc = await userDocRef.get();

      if (!userDoc.exists) {
        // Create user document immediately after OTP verification
        await userDocRef.set({
          'uid': uid,
          'phoneNumber': widget.phoneNumber,
          'createdAt': FieldValue.serverTimestamp(),
          'walletBalance': 0,
          'bankBalance': 1000000,
          'usertype': 'customer',
          'username': '',
          'facialId': null, // Face registration pending
        });

        if (!mounted) return;
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    FaceRegisterScreen(uid: uid, phoneNumber: widget.phoneNumber)));
      } else {
        // User exists → check facialId
        final facialId = userDoc.data()?['facialId'];
        if (facialId != null && facialId.toString().trim().isNotEmpty) {
          if (!mounted) return;
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => HomeScreen()));
        } else {
          if (!mounted) return;
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      FaceRegisterScreen(uid: uid, phoneNumber: widget.phoneNumber)));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid OTP")),
      );
      setState(() {
        otpValue = "";
        _otpController.clear();
      });
    } finally {
      setState(() => _isVerifying = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Widget buildOtpBoxes(String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: List.generate(6, (index) {
        final char = index < text.length ? text[index] : '';
        return Container(
          width: 40,
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(
              color:
              char.isNotEmpty ? Colors.black : Colors.grey.shade300,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            char,
            style: const TextStyle(
              fontSize: 22,
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 90),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Verify your mobile number',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'This verifies your identity and helps you securely log in to FacePe',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 25),
                  Text(
                    'Enter OTP sent to ${_formatPhoneNumber(widget.phoneNumber)}',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              child: Stack(
                children: [
                  buildOtpBoxes(otpValue),
                  TextField(
                    controller: _otpController,
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      color: Colors.transparent, // hide actual text
                      fontSize: 1,
                    ),
                    cursorColor: Colors.deepPurple,
                    decoration: const InputDecoration(
                      counterText: "",
                      border: InputBorder.none,
                    ),
                    onChanged: (value) {
                      setState(() => otpValue = value);
                      if (value.length == 6 && !_isVerifying) {
                        _verifyOTP();
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: resendSeconds > 0
                    ? Text(
                  'Resend OTP in $resendSeconds',
                  style: const TextStyle(color: Colors.black54),
                )
                    : TextButton(
                  onPressed: _sendOTP,
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text(
                    'Resend OTP',
                    style: TextStyle(color: Colors.deepPurple),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
