import 'package:flutter/material.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/merchant_service.dart';
import '../../widgets/common.dart';

class WithdrawScreen extends StatefulWidget {
  final String merchantId;
  final String merchantName;
  const WithdrawScreen({super.key, required this.merchantId, this.merchantName = ''});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  late final Stream<Map<String, dynamic>> _m = MerchantService.stream(widget.merchantId);
  late final Stream<List<Map<String, dynamic>>> _w = MerchantService.withdrawals(merchantId: widget.merchantId);
  final _amount = TextEditingController();
  final _phone = TextEditingController();
  String _method = 'EVC Plus';
  bool _busy = false;

  Future<void> _request(Map<String, dynamic> m) async {
    final a = double.tryParse(_amount.text.trim().replaceAll(',', '.')) ?? 0;
    if (_phone.text.trim().isEmpty) return snack(context, 'Geli lambarka lacagta loo dirayo');
    setState(() => _busy = true);
    try {
      await MerchantService.requestWithdraw(
        merchantId: widget.merchantId,
        merchantName: toStr(m['name']).isEmpty ? widget.merchantName : toStr(m['name']),
        amount: a,
        phone: _phone.text,
        method: _method,
      );
      _amount.clear();
      if (mounted) snack(context, '✅ Codsiga waa la diray — admin-ka ayaa ansixin doona', ok: true);
    } catch (e) {
      if (mounted) snack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Withdraw')),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: _m,
        builder: (context, ms) {
          final m = ms.data ?? const {};
          if (_phone.text.isEmpty && toStr(m['merchantPhone']).isNotEmpty) _phone.text = toStr(m['merchantPhone']);
          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: _w,
            builder: (context, ws) {
              final list = ws.data ?? const [];
              final pending = list.where((w) => w['status'] == 'pending').fold<double>(0, (s, w) => s + toNum(w['amount']));
              final wallet = toNum(m['wallet']);
              return ListView(padding: const EdgeInsets.all(16), children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: LC.black, borderRadius: BorderRadius.circular(22)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Available to withdraw', style: TextStyle(color: Colors.white70)),
                    Text(money(wallet - pending),
                        style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('Wallet ${money(wallet)} • Pending ${money(pending)} • Withdrawn ${money(toNum(m['totalWithdrawn']))}',
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ]),
                ),
                const SizedBox(height: 16),
                WhiteCard(
                  margin: EdgeInsets.zero,
                  child: Column(children: [
                    TextField(
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Amount (USD)', prefixIcon: Icon(Icons.attach_money_rounded)),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _method,
                      decoration: const InputDecoration(labelText: 'Method'),
                      items: AppConfig.paymentMethods
                          .where((x) => x != 'Cash on Delivery')
                          .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                          .toList(),
                      onChanged: (v) => setState(() => _method = v!),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone / account', prefixIcon: Icon(Icons.phone_rounded)),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: LC.orange),
                        onPressed: _busy ? null : () => _request(m),
                        child: _busy
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                            : const Text('Request Withdraw'),
                      ),
                    ),
                  ]),
                ),
                const SectionHeader('History'),
                if (list.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Weli codsi ma jiro', style: TextStyle(color: LC.muted)))),
                for (final w in list)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: LC.line)),
                    child: Row(children: [
                      CircleAvatar(
                        backgroundColor: statusColor(toStr(w['status'])).withValues(alpha: 0.1),
                        child: Icon(Icons.payments_rounded, color: statusColor(toStr(w['status']))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(money(toNum(w['amount'])), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                          Text('${w['method'] ?? ''} • ${w['phone'] ?? ''}', style: const TextStyle(color: LC.muted, fontSize: 12)),
                          Text(fmtDate(toDate(w['createdAt'])), style: const TextStyle(color: LC.muted, fontSize: 11.5)),
                          if (toStr(w['reason']).isNotEmpty)
                            Text('Sabab: ${w['reason']}', style: const TextStyle(color: LC.red, fontSize: 12)),
                        ]),
                      ),
                      StatusChip(toStr(w['status'])),
                    ]),
                  ),
              ]);
            },
          );
        },
      ),
    );
  }
}
