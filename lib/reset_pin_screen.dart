import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

class ResetPinScreen extends StatefulWidget {
  final String uid;
  const ResetPinScreen({required this.uid, super.key});

  @override
  State<ResetPinScreen> createState() => _ResetPinScreenState();
}

class _ResetPinScreenState extends State<ResetPinScreen> {
  final List<String> _enteredDigits = [];
  String? _oldPinHash;
  String? _firstNewPin;
  String? _errorMessage;
  bool _saving = false;
  int step = 1; // 1=verify old, 2=set new, 3=confirm new

  final Color _bg = Colors.white;
  final Color _ash = const Color(0xFFE6E6E6);
  final Color _gridLine = const Color(0xFFD6D6D6);
  String? _pressedKey;

  @override
  void initState() {
    super.initState();
    _loadOldHash();
  }

  Future<void> _loadOldHash() async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
    if (doc.exists) {
      setState(() {
        _oldPinHash = doc['upiPinHash'];
      });
    }
  }

  void _onKeyTapDown(String key) => setState(() => _pressedKey = key);
  void _onKeyTapUp(String key) => setState(() => _pressedKey = null);

  void _onKeyPress(String value) {
    if (_saving) return;
    setState(() {
      _errorMessage = null;
      if (value == 'back') {
        if (_enteredDigits.isNotEmpty) _enteredDigits.removeLast();
      } else if (value == 'submit') {
        if (_enteredDigits.length == 4) {
          if (step == 1) {
            // Verify old PIN
            final enteredHash = _hashPin(_enteredDigits.join());
            if (enteredHash != _oldPinHash) {
              _errorMessage = "Incorrect old PIN";
              _enteredDigits.clear();
              return;
            }
            step = 2;
            _enteredDigits.clear();
          } else if (step == 2) {
            _firstNewPin = _enteredDigits.join();
            step = 3;
            _enteredDigits.clear();
          } else if (step == 3) {
            if (_enteredDigits.join() != _firstNewPin) {
              _errorMessage = "PINs do not match";
              _enteredDigits.clear();
              return;
            }
            _savePin(_enteredDigits.join());
          }
        }
      } else {
        if (_enteredDigits.length < 4) {
          _enteredDigits.add(value);
        }
      }
      _pressedKey = null;
    });
  }

  String _hashPin(String pin) {
    return sha256.convert(utf8.encode(pin)).toString();
  }

  Future<void> _savePin(String pin) async {
    setState(() => _saving = true);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .update({'upiPinHash': _hashPin(pin)});
    setState(() => _saving = false);

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        Future.delayed(const Duration(milliseconds: 900), () {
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
                const Text('PIN updated successfully', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    Navigator.pop(context);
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
        _onKeyPress(label == 'BACKSPACE' ? 'back' : label.toLowerCase() == 'submit' ? 'submit' : label);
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
    String title;
    if (step == 1) {
      title = 'ENTER PREVIOUS UPI PIN';
    } else if (step == 2) {
      title = 'SET NEW 4-DIGIT UPI PIN';
    } else {
      title = 'CONFIRM 4-DIGIT UPI PIN';
    }

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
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
            const SizedBox(height: 175),
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            _buildPinDots(),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13)),
            ],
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
                        Row(
                          children: [
                            Expanded(child: _buildKey('1')),
                            Expanded(child: _buildKey('2')),
                            Expanded(child: _buildKey('3')),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(child: _buildKey('4')),
                            Expanded(child: _buildKey('5')),
                            Expanded(child: _buildKey('6')),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(child: _buildKey('7')),
                            Expanded(child: _buildKey('8')),
                            Expanded(child: _buildKey('9')),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(child: _buildKey('BACKSPACE', isBackspace: true)),
                            Expanded(child: _buildKey('0')),
                            Expanded(child: _buildKey('SUBMIT')),
                          ],
                        ),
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
