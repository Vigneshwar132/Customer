// lib/add_balance_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'wallet_history_screen.dart';
import 'setupi_pin_screen.dart';
import 'upi_pin_entry_screen.dart';

class AddBalanceScreen extends StatefulWidget {
  final String uid;
  const AddBalanceScreen({required this.uid, super.key});

  @override
  State<AddBalanceScreen> createState() => _AddBalanceScreenState();
}

class _AddBalanceScreenState extends State<AddBalanceScreen> {
  final _amountController = TextEditingController();
  bool _loading = false;
  int bankBalance = 1000000;
  bool _isAmountEntered = false;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() {
      setState(() {
        _isAmountEntered = _amountController.text.trim().isNotEmpty;
      });
    });
  }

  Future<bool> _hasUpiPin() async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
    if (!doc.exists) return false;
    return (doc.data()?['upiPinHash']) != null;
  }

  void _proceed() async {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount')));
      return;
    }
    if (amount > bankBalance.toDouble()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Amount exceeds bank balance')));
      return;
    }
    final hasPin = await _hasUpiPin();
    if (!hasPin) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SetupPinScreen(uid: widget.uid)),
      );
      return;
    }

    // Push to UPI PIN Entry screen for top-up
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UpiPinEntryScreen(
          uid: widget.uid,
          purpose: UpiPurpose.walletTopup,
          amount: amount,
          bankName: 'State Bank of India',
          accountNumber: 'XXXX1234',
        ),
      ),
    ).then((_) => setState(() {})); // refresh after coming back
  }

  void _showHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WalletHistoryScreen(uid: widget.uid)),
    );
  }

  bool _isHistoryPressed = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text('Top up Wallet', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter amount (₹)',
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: '₹ 100',
              ),
              style: const TextStyle(color: Colors.black),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isAmountEntered ? _proceed : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isAmountEntered ? Colors.purple : Colors.grey[300],
                  foregroundColor: _isAmountEntered ? Colors.white : Colors.black54,
                  textStyle: const TextStyle(fontSize: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6), // less rounded
                  ),
                ),
                child: const Text('PROCEED TO TOP-UP'),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: _showHistory,
              borderRadius: BorderRadius.circular(8),
              onHighlightChanged: (val) {
                setState(() => _isHistoryPressed = val);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
                decoration: BoxDecoration(
                  color: _isHistoryPressed ? Colors.grey.shade300 : Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Wallet Transaction History',
                  style: TextStyle(fontSize: 16, color: Colors.black),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



