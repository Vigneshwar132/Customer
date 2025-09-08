import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum UpiPurpose { walletTopup, merchantPayment }

class UpiPinEntryScreen extends StatefulWidget {
  final String uid;
  final UpiPurpose purpose;
  final double amount;
  final String bankName;
  final String accountNumber;

  // ✅ New (only for merchant payments)
  final String? merchantId;
  final String? merchantName;
  final String? method;

  const UpiPinEntryScreen({
    Key? key,
    required this.uid,
    required this.purpose,
    required this.amount,
    required this.bankName,
    required this.accountNumber,
    this.merchantId,
    this.merchantName,
    this.method,
  }) : super(key: key);

  @override
  State<UpiPinEntryScreen> createState() => _UpiPinEntryScreenState();
}

class _UpiPinEntryScreenState extends State<UpiPinEntryScreen> {
  final List<String> _enteredDigits = [];
  bool _verifying = false;
  String? _errorMessage;

  final Color _bg = Colors.white;
  final Color _ash = const Color(0xFFE6E6E6);
  final Color _gridLine = const Color(0xFFD6D6D6);
  final Color _warningBg = const Color(0xFFFFF4D9);
  final Color _warningIconBg = const Color(0xFFFFE69A);

  String get _maskedAccount {
    final acc = widget.accountNumber.replaceAll(' ', '');
    if (acc.length <= 4) return acc;
    final last = acc.substring(acc.length - 4);
    return 'XXXX$last';
  }

  String? _pressedKey;

  void _onKeyTapDown(String key) => setState(() => _pressedKey = key);
  void _onKeyTapUp(String key) => setState(() => _pressedKey = null);

  void _onKeyPress(String value) {
    if (_verifying) return;
    setState(() {
      _errorMessage = null;
      if (value == 'back') {
        if (_enteredDigits.isNotEmpty) _enteredDigits.removeLast();
      } else if (value == 'submit') {
        if (_enteredDigits.length == 4) _verifyUpiPin();
      } else {
        if (_enteredDigits.length < 4) {
          _enteredDigits.add(value);
        }
      }
      _pressedKey = null;
    });
  }

  Future<void> _verifyUpiPin() async {
    if (_verifying) return;
    setState(() => _verifying = true);

    try {
      final userRef = FirebaseFirestore.instance.collection('users').doc(widget.uid);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snap = await transaction.get(userRef);
        if (!snap.exists) throw Exception('User not found');

        final data = snap.data()!;
        final storedHash = data['upiPinHash'];
        if (storedHash == null) throw Exception('UPI PIN not set');

        final enteredPin = _enteredDigits.join();
        final enteredHash = sha256.convert(utf8.encode(enteredPin)).toString();

        if (enteredHash != storedHash) throw Exception('Incorrect UPI PIN');

        // ✅ Handle Wallet Topup
        if (widget.purpose == UpiPurpose.walletTopup) {
          final currentWallet = (data['walletBalance'] ?? 0).toDouble();
          final currentBank = (data['bankBalance'] ?? 0).toDouble();

          if (currentBank < widget.amount) throw Exception('Insufficient bank balance');

          transaction.update(userRef, {
            'walletBalance': currentWallet + widget.amount,
            'bankBalance': currentBank - widget.amount,
          });

          final txRef = FirebaseFirestore.instance.collection('walletTopups').doc();
          transaction.set(txRef, {
            'uid': FirebaseAuth.instance.currentUser!.uid,
            'amount': widget.amount,
            'timestamp': FieldValue.serverTimestamp(),
            'type': 'wallet_topup',
          });
        }

        // ✅ Handle Merchant Payment
        if (widget.purpose == UpiPurpose.merchantPayment) {
          if (widget.merchantId == null) throw Exception("Merchant not provided");

          final currentWallet = (data['walletBalance'] ?? 0).toDouble();
          if (currentWallet < widget.amount) throw Exception("Insufficient wallet balance");

          // Deduct from customer wallet
          transaction.update(userRef, {
            'walletBalance': currentWallet - widget.amount,
          });

          // Add to merchant wallet
          final merchantRef =
          FirebaseFirestore.instance.collection('active_merchants').doc(widget.merchantId);
          final merchantSnap = await transaction.get(merchantRef);
          if (!merchantSnap.exists) throw Exception("Merchant not found");

          final merchantWallet =
          (merchantSnap.data()?['MerchantWalletBalance'] ?? 0).toDouble();
          transaction.update(merchantRef, {
            'MerchantWalletBalance': merchantWallet + widget.amount,
          });

          // Record transaction
          final mtxRef = FirebaseFirestore.instance.collection('merchantPayments').doc();
          transaction.set(mtxRef, {
            'merchantId': widget.merchantId,
            'merchantName': widget.merchantName ?? "",
            'customerUid': FirebaseAuth.instance.currentUser!.uid,
            'amount': widget.amount,
            'method': widget.method ?? "mobile",
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
      });

      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          Future.delayed(const Duration(milliseconds: 850), () {
            if (Navigator.of(ctx).canPop()) Navigator.of(ctx).pop();
          });
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: SizedBox(
              height: 140,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.green.shade700,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, color: Colors.white, size: 40),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.purpose == UpiPurpose.walletTopup
                        ? 'Wallet Topup Successful'
                        : 'Payment Successful',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
            (route) => false,
      );
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _enteredDigits.clear();
        _verifying = false;
      });
    }
  }

  Widget _buildPinDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (i) {
        final filled = i < _enteredDigits.length;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: filled ? Colors.black : Colors.transparent,
            border: Border.all(color: Colors.black, width: 1.4),
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }

  Widget _buildKey(String label, {bool isBackspace = false, bool showTopBorder = true}) {
    final bool isPressed = _pressedKey == label;
    final Color bgColor = isPressed ? Colors.grey.shade200 : Colors.white;
    final Color iconOrTextColor = Colors.black;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _onKeyTapDown(label),
      onTapUp: (_) {
        _onKeyTapUp(label);
        _onKeyPress(
            label == 'BACKSPACE' ? 'back' : label.toLowerCase() == 'submit' ? 'submit' : label);
      },
      onTapCancel: () => _onKeyTapUp(label),
      child: Container(
        alignment: Alignment.center,
        height: 52,
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(
            top: showTopBorder ? BorderSide(color: _gridLine, width: 1) : BorderSide.none,
            right: BorderSide(color: _gridLine, width: 1),
            bottom: BorderSide(color: _gridLine, width: 1),
          ),
        ),
        child: isBackspace
            ? Icon(Icons.backspace_outlined, color: iconOrTextColor, size: 24)
            : Text(
          label,
          style: TextStyle(
            fontSize: label.toLowerCase() == 'submit' ? 18 : 22,
            fontWeight: FontWeight.w500,
            color: iconOrTextColor,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final toText = widget.purpose == UpiPurpose.merchantPayment
        ? widget.merchantName ?? "Merchant"
        : 'FACEPE';
    final sendingText = '₹${widget.amount.toStringAsFixed(2)}';

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context, false),
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Container(width: double.infinity, height: 1, color: _gridLine),

            // Bank info + UPI logo
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 6, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.bankName,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black)),
                        const SizedBox(height: 2),
                        Text(_maskedAccount,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 6.0),
                    child: SizedBox(
                      height: 44,
                      width: 92,
                      child: Image.asset('assets/upi_logo.png', fit: BoxFit.contain),
                    ),
                  ),
                ],
              ),
            ),

            // To / Sending info
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: _ash, borderRadius: BorderRadius.circular(4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('To:', style: TextStyle(fontSize: 13, color: Colors.black54)),
                      const Spacer(),
                      Text(toText, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('Sending:', style: TextStyle(fontSize: 13, color: Colors.black54)),
                      const Spacer(),
                      Text(sendingText, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 68),

            const Text('ENTER 4-DIGIT UPI PIN', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),

            _buildPinDots(),

            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13)),
            ],

            const SizedBox(height: 54),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                decoration: BoxDecoration(color: _warningBg, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: _warningIconBg, shape: BoxShape.circle),
                      child: const Center(
                        child: Text('!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.black87)),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'You are SENDING $sendingText to $toText',
                        style: const TextStyle(fontSize: 12, color: Colors.black87),
                        textAlign: TextAlign.left,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 38),
            const Spacer(),

            // Keypad
            Container(
              color: _ash,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    color: Colors.white,
                    child: Column(
                      children: [
                        Row(children: [Expanded(child: _buildKey('1')), Expanded(child: _buildKey('2')), Expanded(child: _buildKey('3'))]),
                        Row(children: [Expanded(child: _buildKey('4')), Expanded(child: _buildKey('5')), Expanded(child: _buildKey('6'))]),
                        Row(children: [Expanded(child: _buildKey('7')), Expanded(child: _buildKey('8')), Expanded(child: _buildKey('9'))]),
                        Row(children: [
                          Expanded(child: _buildKey('BACKSPACE', isBackspace: true)),
                          Expanded(child: _buildKey('0')),
                          Expanded(child: _buildKey('SUBMIT')),
                        ]),
                      ],
                    ),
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
