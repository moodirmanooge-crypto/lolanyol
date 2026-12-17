import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/order.dart';
import '../../services/order_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';

class OrdersScreen extends StatefulWidget {
  final String initial; // all · pending · shipped · delivered · cancelled
  const OrdersScreen({super.key, this.initial = 'all'});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late String _tab = widget.initial;
  late final Stream<List<LolOrder>> _s = OrderService.mine();
  static const _tabs = ['all', 'pending', 'shipped', 'delivered', 'cancelled'];

  bool _match(LolOrder o) {
    if (_tab == 'all') return true;
    if (_tab == 'pending') return o.status == 'pending' || o.status == 'approved';
    return o.status == _tab;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: StreamBuilder<List<LolOrder>>(
        stream: _s,
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: LC.burgundy));
          final list = s.data!.where(_match).toList();
          return Column(
            children: [
              SizedBox(
                height: 54,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  children: _tabs
                      .map((t) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(statusLabel(t == 'all' ? 'All' : t)),
                              selected: _tab == t,
                              showCheckmark: false,
                              labelStyle:
                                  TextStyle(color: _tab == t ? Colors.white : LC.black, fontWeight: FontWeight.w700),
                              onSelected: (_) => setState(() => _tab = t),
                            ),
                          ))
                      .toList(),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(icon: Icons.receipt_long_outlined, title: 'Dalab ma jiro')
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final o = list[i];
                          return FadeSlideIn(
                            index: i,
                            child: OrderCard(
                            o,
                            actions: [
                              if (o.status == 'pending')
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                      foregroundColor: LC.red, side: const BorderSide(color: LC.red), minimumSize: const Size(64, 44)),
                                  onPressed: () async {
                                    if (await confirmDialog(context,
                                        title: 'Cancel order?', yes: 'Cancel order', danger: true)) {
                                      await OrderService.cancelByCustomer(o);
                                    }
                                  },
                                  child: const Text('Cancel order'),
                                ),
                            ],
                          ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
