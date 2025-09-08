import 'package:flutter/material.dart';
import 'package:country_picker/country_picker.dart';
import 'otp_screen.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  String enteredDigits = '';
  bool isValid = false;
  int maxDigits = 10;

  late Country _selectedCountry;
  String get phoneNumber => '+${_selectedCountry.phoneCode}$enteredDigits';

  @override
  void initState() {
    super.initState();
    _selectedCountry = Country(
      phoneCode: '91',
      countryCode: 'IN',
      e164Sc: 0,
      geographic: true,
      level: 1,
      name: 'India',
      example: '9123456789',
      displayName: 'India',
      displayNameNoCountryCode: 'India',
      e164Key: '',
    );
    maxDigits = _selectedCountry.example.length;
  }

  void _onProceed() {
    if (isValid) {
      Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (context, animation, secondaryAnimation) =>
              OTPScreen(phoneNumber: phoneNumber),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            const curve = Curves.ease;
            final tween =
            Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
        ),
      );
    }
  }

  void _showCountryPicker() {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      onSelect: (Country country) {
        setState(() {
          _selectedCountry = country;
          maxDigits = country.example.length;
          enteredDigits = '';
          isValid = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: MediaQuery.of(context).size.height * 0.15,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Log in with your FacePe Account',
              style: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "We will create an account if you don't have one.",
              style: TextStyle(color: Colors.black54, fontSize: 14),
            ),
            const SizedBox(height: 30),

            // Country picker + phone number input
            Row(
              children: [
                GestureDetector(
                  onTap: _showCountryPicker,
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black, width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Text(
                          _selectedCountry.flagEmoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '+${_selectedCountry.phoneCode}',
                          style:
                          const TextStyle(color: Colors.black, fontSize: 18),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_drop_down, color: Colors.black),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    keyboardType: TextInputType.number,
                    maxLength: maxDigits,
                    decoration: const InputDecoration(
                      hintText: 'Enter number',
                      counterText: '',
                    ),
                    style: const TextStyle(color: Colors.black, fontSize: 18),
                    onChanged: (value) {
                      setState(() {
                        enteredDigits = value;
                        isValid = value.length == maxDigits;
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),
            SizedBox(
              width: size.width,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  isValid ? Colors.black : Colors.grey.shade300,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: isValid ? _onProceed : null,
                child: const Text(
                  'PROCEED',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 90),
            const Text.rich(
              TextSpan(
                text: 'By proceeding, you are agreeing to FacePe’s ',
                style: TextStyle(color: Colors.black54, fontSize: 12),
                children: [
                  TextSpan(
                    text: 'Privacy policy',
                    style: TextStyle(color: Colors.blue),
                  ),
                  TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Terms & Conditions',
                    style: TextStyle(color: Colors.blue),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
