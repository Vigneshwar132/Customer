import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import 'theme_notifier.dart';
import 'profile_screen.dart';
import 'add_balance_screen.dart';
import 'setupi_pin_screen.dart';
import 'transactions_list_widget.dart';
import 'reset_pin_screen.dart';
import 'merchant_payment_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  Map<String, dynamic>? userData;
  bool menuOpen = false;
  int _selectedIndex = 0; // for bottom nav

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    if (uid == null) return;
    final doc =
    await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (doc.exists) {
      setState(() => userData = doc.data());
    }
  }

  void _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(uid: uid!)),
    );
    _loadUser();
  }

  void _toggleMenu() {
    setState(() => menuOpen = !menuOpen);
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
  }

  void _closeMenu() {
    if (menuOpen) setState(() => menuOpen = false);
  }

  Future<void> _searchMerchant() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Search Merchant"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Enter mobile number or username",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final query = controller.text.trim();
              if (query.isEmpty) return;

              // Search in merchants
              final snap = await FirebaseFirestore.instance
                  .collection('merchants')
                  .where('phoneNumber', isEqualTo: query)
                  .get();

              var doc = snap.docs.isNotEmpty ? snap.docs.first : null;

              if (doc == null) {
                // Try username
                final snap2 = await FirebaseFirestore.instance
                    .collection('merchants')
                    .where('username', isEqualTo: query)
                    .get();
                if (snap2.docs.isNotEmpty) doc = snap2.docs.first;
              }

              if (doc != null) {
                if (!mounted) return;
                Navigator.pop(context); // close search

                final merchantId = doc.id;
                final merchantData = doc.data() as Map<String, dynamic>?;

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MerchantPaymentScreen(
                      merchantId: merchantId,
                      merchantName: merchantData?['username'] ?? "Merchant",
                      merchantPhone: merchantData?['phoneNumber'] ?? "",
                      method: "mobile",
                    ),
                  ),
                );
              }
              else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Merchant not found")),
                );
              }
            },
            child: const Text("Search"),
          ),
        ],
      ),
    );
  }

  Future<void> _scanQr() async {
    // simple QR scanner page
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QRScannerPage()),
    );
    if (result != null && result is String) {
      // result should be merchantId
      final doc = await FirebaseFirestore.instance
          .collection('merchants')
          .doc(result)
          .get();
      if (doc.exists) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MerchantPaymentScreen(
              merchantId: doc.id,
              merchantName: doc['username'] ?? "Merchant",
              merchantPhone: doc['phoneNumber'] ?? "",
              method: "qr",
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid QR code")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDarkMode = themeNotifier.themeMode == ThemeMode.dark;

    final username = (userData != null &&
        (userData!['username'] ?? '').toString().trim().isNotEmpty)
        ? userData!['username']
        : null;
    bool hasUpiPin = userData != null && userData!['upiPinHash'] != null;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeMenu,
              child: Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _openProfile,
                          child: userData != null &&
                              userData!['profilePic'] != null
                              ? CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.black,
                            backgroundImage:
                            NetworkImage(userData!['profilePic']),
                          )
                              : CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.transparent,
                            child: Icon(Icons.person,
                                size: 36,
                                color: Theme.of(context).iconTheme.color),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                username != null
                                    ? 'Hello $username'
                                    : 'Welcome',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.color),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Good to see you',
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.color
                                        ?.withOpacity(0.6)),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: Icon(Icons.notifications_none,
                              color: Theme.of(context).iconTheme.color),
                        ),
                        IconButton(
                          onPressed: _searchMerchant,
                          icon: Icon(Icons.search,
                              color: Theme.of(context).iconTheme.color),
                        ),
                        IconButton(
                          onPressed: _toggleMenu,
                          icon: Icon(Icons.menu,
                              color: Theme.of(context).iconTheme.color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Balance card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Theme.of(context).dividerColor),
                        boxShadow: [
                          BoxShadow(
                              color: Theme.of(context)
                                  .shadowColor
                                  .withOpacity(0.05),
                              blurRadius: 6)
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Balance',
                              style: TextStyle(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.color
                                      ?.withOpacity(0.6))),
                          const SizedBox(height: 8),
                          StreamBuilder<DocumentSnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(uid)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return Text('₹ 0',
                                    style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.color));
                              }
                              final data = snapshot.data!.data()
                              as Map<String, dynamic>? ??
                                  {};
                              final balance = data['walletBalance'] ?? 0;
                              return Text(
                                '₹ $balance',
                                style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.color),
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _actionButton(
                                  'Topup', Icons.add_circle_outline, () {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            AddBalanceScreen(uid: uid!)));
                              }),
                              _actionButton('Send', Icons.send_outlined, () {}),
                              _actionButton('Request',
                                  Icons.request_page_outlined, () {}),
                              _actionButton(
                                  'More', Icons.more_horiz, () {}),
                            ],
                          )
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),
                    Text(
                      'Transactions',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color:
                          Theme.of(context).textTheme.bodyLarge?.color),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TransactionsListWidget(uid: uid!),
                    ),
                  ],
                ),
              ),
            ),

            // Menu Panel
            AnimatedPositioned(
              duration: const Duration(milliseconds: 220),
              right: menuOpen ? 0 : -240,
              top: 0,
              bottom: 0,
              width: 240,
              child: SafeArea(
                child: Material(
                  color: Theme.of(context).brightness == Brightness.light
                      ? const Color(0xFFFAF9F6)
                      : Colors.grey[900],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 20, horizontal: 12),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Setup/Reset UPI PIN
                          TextButton(
                            onPressed: () {
                              _toggleMenu();
                              if (hasUpiPin) {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            ResetPinScreen(uid: uid!))).then(
                                        (_) => _loadUser());
                              } else {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            SetupPinScreen(uid: uid!))).then(
                                        (_) => _loadUser());
                              }
                            },
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                hasUpiPin ? 'Reset UPI PIN' : 'Setup UPI PIN',
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.color),
                              ),
                            ),
                          ),
                          const Divider(),

                          // Theme toggle
                          ListTile(
                            leading: Icon(
                              isDarkMode
                                  ? Icons.dark_mode
                                  : Icons.light_mode,
                              color: isDarkMode ? Colors.amber : Colors.blueGrey,
                            ),
                            title: const Text('Dark Mode'),
                            trailing: Switch(
                              value: isDarkMode,
                              onChanged: (val) {
                                themeNotifier.toggleTheme(val);
                              },
                            ),
                          ),
                          const Divider(),

                          // Logout
                          TextButton(
                            onPressed: () async {
                              await _logout();
                            },
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Logout',
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.color),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) {
            _scanQr();
          }
          // index 2 = Transactions (no action yet)
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.qr_code_scanner), label: "Scan"),
          BottomNavigationBarItem(
              icon: Icon(Icons.history), label: "History"),
        ],
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, VoidCallback onTap) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(40),
          child: Container(
            width: 50,
            height: 50,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.blue, width: 1.8),
            ),
            child: Icon(icon, color: Colors.blue, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
              color: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.color
                  ?.withOpacity(0.6)),
        ),
      ],
    );
  }
}

// --- QR Scanner Page ---


class QRScannerPage extends StatelessWidget {
  const QRScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan QR")),
      body: MobileScanner(
        onDetect: (capture) {
          final List<Barcode> barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            final String? value = barcode.rawValue;
            if (value != null) {
              Navigator.pop(context, value); // return scanned QR value
              break; // avoid multiple triggers
            }
          }
        },
      ),
    );
  }
}

