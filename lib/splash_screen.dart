import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'phone_login_screen.dart';
import 'home_screen.dart';
import 'face_register_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    await Future.delayed(const Duration(seconds: 2));

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // No user logged in → phone login
      _goTo(const PhoneLoginScreen());
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        final facialId = data['facialId'];

        if (facialId != null && facialId.toString().trim().isNotEmpty) {
          _goTo(HomeScreen());
        } else {
          _goTo(FaceRegisterScreen(
            uid: user.uid,
            phoneNumber: data['phoneNumber'] ?? '',
          ));
        }
      } else {
        // No Firestore record → sign out and back to login
        await FirebaseAuth.instance.signOut();
        _goTo(const PhoneLoginScreen());
      }
    } catch (e) {
      _goTo(const PhoneLoginScreen());
    }
  }

  void _goTo(Widget screen) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Text(
          "FacePe",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.black,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }
}
