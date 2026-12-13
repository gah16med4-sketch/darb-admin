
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

  bool updating = false;

  final Map<String, String> statusNames = {
    'pending': 'قيد الانتظار',
    'accepted': 'مقبول',
    'rejected': 'مرفوض',
    'delivered': 'تم التوصيل',
  };

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  void loadOrders() {
    ordersFuture = Supabase.instance.client
        .from('orders')
        .select('''
          *,
          order_items (
            id,
            product_id,
            quantity,
            price,
            products (
              name
            )
          )
        ''')
        .order('created_at', ascending: false);
  }

  String valueText(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'غير محدد';
    }
    return value.toString();
  }

  String statusText(dynamic status) {
    return statusNames[status.toString()] ?? 'غير معروف';
  }

  String dateText(dynamic value) {
    if (value == null) return 'غير محدد';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return 'غير محدد';

    return date.toLocal().toString().substring(0, 16);
  }

  Future<void> updateOrderStatus(
    int orderId,
    String newStatus,
  ) async {
    setState(() {
      updating = true;
    });

    try {
      await Supabase.instance.client.rpc(
        'admin_update_order_status',
        params: {
          'target_order_id': orderId,
          'new_status': newStatus,
        },
      );

      if (!mounted) return;

      setState(() {
        loadOrders();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تحديث حالة الطلب بنجاح'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل تحديث الطلب: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          updating = false;
        });
      }
    }
  }

  Widget buildOrderProducts(dynamic items) {
    final products = items is List ? items : [];

    if (products.isEmpty) {
      return const Text('لا توجد منتجات مرتبطة بهذا الطلب');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'المنتجات المطلوبة:',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        ...products.map((item) {
          final product = item['products'];
          final name = product is Map
              ? valueText(product['name'])
              : 'منتج غير معروف';

          final quantity =
              item['quantity'] ?? 0;
          final price =
              double.tryParse(item['price'].toString()) ?? 0;

          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text('الكمية: $quantity'),
                Text('سعر القطعة: $price شيكل'),
                Text(
                  'المجموع: ${(price * (quantity as num)).toStringAsFixed(2)} شيكل',
                ),
              ],
            ),
          );
        }),
      ],
    );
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
                  final currentStatus =
                      order['status']?.toString() ?? 'pending';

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
                          Text('الزبون: ${valueText(order['customer_name'])}'),
                          Text('الهاتف: ${valueText(order['customer_phone'])}'),
                          Text('العنوان: ${valueText(order['delivery_address'])}'),
                          Text('الإجمالي: ${valueText(order['total'])} شيكل'),
                          Text('رسوم التوصيل: ${valueText(order['delivery_fee'])} شيكل'),
                          Text('الدفع: ${valueText(order['payment_method'])}'),
                          Text(
                            'الحالة: ${statusText(currentStatus)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                          Text('تاريخ الطلب: ${dateText(order['created_at'])}'),
                          const Divider(),
                          buildOrderProducts(order['order_items']),
                          const SizedBox(height: 12),
                          const Text(
                            'تغيير حالة الطلب:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: statusNames.containsKey(currentStatus)
                                ? currentStatus
                                : null,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            hint: const Text('اختر الحالة'),
                            items: statusNames.entries.map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry.key,
                                child: Text(entry.value),
                              );
                            }).toList(),
                            onChanged: updating
                                ? null
                                : (value) {
                                    if (value != null &&
                                        value != currentStatus) {
                                      updateOrderStatus(
                                        (order['id'] as num).toInt(),
                                        value,
                                      );
                                    }
                                  },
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
