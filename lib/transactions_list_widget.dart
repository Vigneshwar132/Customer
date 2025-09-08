// lib/transactions_list_widget.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TransactionsListWidget extends StatefulWidget {
  final String uid;
  const TransactionsListWidget({required this.uid, super.key});

  @override
  State<TransactionsListWidget> createState() => _TransactionsListWidgetState();
}

class _TransactionsListWidgetState extends State<TransactionsListWidget> {
  String selected = 'today';

  DateTimeRange _rangeFor(String key) {
    final now = DateTime.now();
    if (key == 'today') {
      final start = DateTime(now.year, now.month, now.day);
      return DateTimeRange(
          start: start, end: start.add(const Duration(days: 1)));
    } else if (key == 'week') {
      // Start from Monday of this week
      final start = now.subtract(Duration(days: now.weekday - 1));
      return DateTimeRange(
        start: DateTime(start.year, start.month, start.day),
        end: now.add(const Duration(days: 1)),
      );
    } else {
      // month
      final start = DateTime(now.year, now.month, 1);
      return DateTimeRange(
        start: start,
        end: now.add(const Duration(days: 1)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = _rangeFor(selected);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _tab('today'),
            _tab('week'),
            _tab('month'),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('merchantPayments')
            // Make sure the field used here matches your Firestore docs
                .where('uid', isEqualTo: widget.uid)
                .where('timestamp',
                isGreaterThanOrEqualTo: Timestamp.fromDate(range.start))
                .where('timestamp',
                isLessThanOrEqualTo: Timestamp.fromDate(range.end))
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, s) {
              if (s.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = s.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(child: Text('No transactions'));
              }
              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final d = docs[i].data()! as Map<String, dynamic>;
                  final name = d['merchantName'] ?? 'Merchant';
                  final amt = d['amount'] ?? 0;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.black,
                      child:
                      const Icon(Icons.store, color: Colors.white),
                    ),
                    title: Text(name,
                        style: const TextStyle(color: Colors.black)),
                    trailing: Text('₹ $amt',
                        style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold)),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _tab(String key) {
    String txt;
    if (key == 'today') {
      txt = 'Today';
    } else if (key == 'week') {
      txt = 'This Week';
    } else {
      txt = 'This Month';
    }

    final active = selected == key;
    return GestureDetector(
      onTap: () => setState(() => selected = key),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: active ? Colors.blue : Colors.transparent,
        ),
        child: Text(
          txt,
          style: TextStyle(
              color: active ? Colors.white : Colors.blue),
        ),
      ),
    );
  }
}
