import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() =>
      _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  late Future<List<Map<String, dynamic>>> ordersFuture;

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  void loadOrders() {
    ordersFuture = Supabase.instance.client
        .from('orders')
        .select()
        .order('created_at', ascending: false);
  }

  String valueText(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'غير محدد';
    }
    return value.toString();
  }

  String dateText(dynamic value) {
    if (value == null) return 'غير محدد';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return 'غير محدد';

    return date.toLocal().toString().substring(0, 16);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('طلبات درب'),
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() {
                  loadOrders();
                });
              },
            ),
          ],
        ),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'حدث خطأ أثناء تحميل الطلبات:\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final orders = snapshot.data ?? [];

            if (orders.isEmpty) {
              return const Center(
                child: Text('لا توجد طلبات حالياً'),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  loadOrders();
                });
                await ordersFuture;
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'طلب رقم: ${order['id']}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(),
                          Text(
                            'الزبون: ${valueText(order['customer_name'])}',
                          ),
                          Text(
                            'الهاتف: ${valueText(order['customer_phone'])}',
                          ),
                          Text(
                            'العنوان: ${valueText(order['delivery_address'])}',
                          ),
                          Text(
                            'الإجمالي: ${valueText(order['total'])} شيكل',
                          ),
                          Text(
                            'رسوم التوصيل: ${valueText(order['delivery_fee'])} شيكل',
                          ),
                          Text(
                            'الدفع: ${valueText(order['payment_method'])}',
                          ),
                          Text(
                            'الحالة: ${valueText(order['status'])}',
                          ),
                          Text(
                            'تاريخ الطلب: ${dateText(order['created_at'])}',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
