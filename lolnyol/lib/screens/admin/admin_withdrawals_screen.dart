import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/merchant_service.dart';
import '../../widgets/common.dart';

class AdminWithdrawalsScreen extends StatefulWidget {
  const AdminWithdrawalsScreen({super.key});

  @override
  State<AdminWithdrawalsScreen> createState() => _AdminWithdrawalsScreenState();
}

class _AdminWithdrawalsScreenState extends State<AdminWithdrawalsScreen> {
  late final Stream<List<Map<String, dynamic>>> _s = MerchantService.withdrawals();
  String _tab = 'pending';
  final Set<String> _busy = {};

  Future<void> _approve(Map<String, dynamic> w) async {
    if (!await confirmDialog(context,
        title: 'Approve payout?',
        body: '${money(toNum(w['amount']))} → ${w['merchantName']} (${w['method']} ${w['phone']})\n\n'
            'Hubi inaad lacagta u dirtay ka hor intaadan ansixin.',
        yes: 'Approve')) {
      return;
    }
    setState(() => _busy.add(w['id']));
    try {
      await MerchantService.approveWithdraw(w);
      if (mounted) snack(context, '✅ Payout approved', ok: true);
    } catch (e) {
      if (mounted) snack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy.remove(w['id']));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payout Requests')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _s,
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final list = s.data!.where((w) => _tab == 'all' || w['status'] == _tab).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'pending', label: Text('Pending')),
                  ButtonSegment(value: 'completed', label: Text('Paid')),
                  ButtonSegment(value: 'rejected', label: Text('Rejected')),
                  ButtonSegment(value: 'all', label: Text('All')),
                ],
                selected: {_tab},
                onSelectionChanged: (v) => setState(() => _tab = v.first),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.payments_outlined, title: 'Codsi ma jiro')
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final w = list[i];
                        final busy = _busy.contains(w['id']);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: LC.line)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(toStr(w['merchantName']), style: const TextStyle(fontWeight: FontWeight.w900)),
                                  Text('${w['merchantId']} • ${fmtDate(toDate(w['createdAt']))}',
                                      style: const TextStyle(color: LC.muted, fontSize: 12)),
                                ]),
                              ),
                              StatusChip(toStr(w['status'])),
                            ]),
                            const SizedBox(height: 8),
                            Text(money(toNum(w['amount'])),
                                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: LC.burgundy)),
                            Text('${w['method']} → ${w['phone']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                            if (w['status'] == 'pending') ...[
                              const SizedBox(height: 12),
                              Row(children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                        foregroundColor: LC.red, side: const BorderSide(color: LC.red), minimumSize: const Size(64, 44)),
                                    onPressed: busy
                                        ? null
                                        : () async {
                                            final r = await askText(context, title: 'Reject — sabab?');
                                            if (r != null) await MerchantService.rejectWithdraw(w, r);
                                          },
                                    child: const Text('Reject'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: LC.green, minimumSize: const Size(64, 44)),
                                    onPressed: busy ? null : () => _approve(w),
                                    child: busy
                                        ? const SizedBox(
                                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                        : const Text('Approve (Paid)'),
                                  ),
                                ),
                              ]),
                            ],
                          ]),
                        );
                      },
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
