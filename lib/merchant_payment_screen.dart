import 'package:flutter/material.dart';
import 'upi_pin_entry_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MerchantPaymentScreen extends StatefulWidget {
  final String merchantId;
  final String merchantName;
  final String merchantPhone;
  final String method;

  const MerchantPaymentScreen({
    super.key,
    required this.merchantId,
    required this.merchantName,
    required this.merchantPhone,
    required this.method,
  });

  @override
  State<MerchantPaymentScreen> createState() => _MerchantPaymentScreenState();
}

class _MerchantPaymentScreenState extends State<MerchantPaymentScreen> {
  final _amountController = TextEditingController();

  void _proceedPayment() {
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter a valid amount")),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UpiPinEntryScreen(
          uid: FirebaseAuth.instance.currentUser!.uid,
          purpose: UpiPurpose.merchantPayment,
          amount: amount,
          bankName: "FacePe Bank", // dummy
          accountNumber: "XXXX1234", // dummy
          merchantId: widget.merchantId,
          merchantName: widget.merchantName,
          method: widget.method,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pay Merchant")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Merchant: ${widget.merchantName}",
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text("Phone: ${widget.merchantPhone}"),
                  const SizedBox(height: 6),
                  Text("Method: ${widget.method}"),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Enter amount",
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _proceedPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
                child: const Text("Proceed"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
