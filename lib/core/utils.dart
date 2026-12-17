import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'theme.dart';

double toNum(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
String toStr(dynamic v) => (v ?? '').toString().trim();
DateTime? toDate(dynamic v) => v is Timestamp ? v.toDate() : null;

String money(num v) => '\$${v.toStringAsFixed(2)}';

String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(DateTime? t) {
  if (t == null) return '';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${two(t.day)}/${two(t.month)}/${t.year} • ${two(h)}:${two(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}';
}

String timeAgo(DateTime? t) {
  if (t == null) return 'just now';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

/// LN-241212-4821
String newOrderCode() {
  final n = DateTime.now();
  final r = Random().nextInt(9000) + 1000;
  return 'LN${n.year % 100}${two(n.month)}${two(n.day)}$r';
}

void snack(BuildContext context, String msg, {bool ok = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: ok ? LC.green : LC.black,
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
    ));
}

Future<bool> confirmDialog(BuildContext context,
    {required String title, String? body, String yes = 'Yes', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel', style: TextStyle(color: LC.muted))),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              minimumSize: const Size(90, 42), backgroundColor: danger ? LC.red : LC.burgundy),
          onPressed: () => Navigator.pop(d, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r == true;
}

Future<String?> askText(BuildContext context,
    {required String title, String initial = '', String hint = '', TextInputType? keyboard}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: keyboard,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(d, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(90, 42)),
          onPressed: () => Navigator.pop(d, c.text),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

Color statusColor(String s) {
  switch (s) {
    case 'approved':
      return LC.blue;
    case 'shipped':
      return LC.amber;
    case 'delivered':
    case 'completed':
      return LC.green;
    case 'cancelled':
    case 'rejected':
    case 'suspended':
      return LC.red;
    default:
      return LC.orange;
  }
}

String statusLabel(String s) => s.isEmpty ? 'Pending' : s[0].toUpperCase() + s.substring(1);
