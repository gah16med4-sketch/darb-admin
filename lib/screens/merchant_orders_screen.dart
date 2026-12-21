
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MerchantOrdersScreen extends StatefulWidget {
  const MerchantOrdersScreen({super.key});

  @override
  State<MerchantOrdersScreen> createState() =>
      _MerchantOrdersScreenState();
}

class _MerchantOrdersScreenState
    extends State<MerchantOrdersScreen> {
  final supabase = Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> ordersFuture;
  bool updating = false;

  final Map<String, String> statusNames = {
    'pending': 'بانتظار موافقة التاجر',
    'accepted': 'تم قبول الطلب',
    'rejected': 'تم رفض الطلب',
    'preparing': 'قيد التجهيز',
    'ready': 'جاهز للتسليم',
    'delivered': 'تم التسليم',
  };

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  void loadOrders() {
    ordersFuture = supabase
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

  String dateText(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'غير محدد';
    return date.toLocal().toString().substring(0, 16);
  }

  List<DropdownMenuItem<String>> statusOptions(
      String status) {
    if (status == 'pending') {
      return const [
        DropdownMenuItem(
          value: 'accepted',
          child: Text('قبول الطلب'),
        ),
        DropdownMenuItem(
          value: 'rejected',
          child: Text('رفض الطلب'),
        ),
      ];
    }

    if (status == 'accepted') {
      return const [
        DropdownMenuItem(
          value: 'preparing',
          child: Text('بدء التجهيز'),
        ),
      ];
    }

    if (status == 'preparing') {
      return const [
        DropdownMenuItem(
          value: 'ready',
          child: Text('جاهز للتسليم'),
        ),
      ];
    }

    return [];
  }

  Future<void> updateOrderStatus(
    int orderId,
    String newStatus,
  ) async {
    setState(() => updating = true);

    try {
      await supabase.rpc(
        'merchant_update_order_status',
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
          content: Text('تعذر تحديث الطلب: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => updating = false);
      }
    }
  }

  Widget buildProducts(dynamic items) {
    final products = items is List ? items : [];

    if (products.isEmpty) {
      return const Text('لا توجد منتجات');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'المنتجات:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...products.map((item) {
          final product = item['products'];
          final name = product is Map
              ? valueText(product['name'])
              : 'منتج غير معروف';

          final quantity = item['quantity'] ?? 0;
          final price =
              double.tryParse(item['price'].toString()) ?? 0;

          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '$name - الكمية: $quantity - السعر: '
              '${price.toStringAsFixed(2)} شيكل',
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
          title: const Text('طلبات متجري'),
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() => loadOrders());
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
                    'حدث خطأ أثناء تحميل الطلبات:\n'
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final orders = snapshot.data ?? [];

            if (orders.isEmpty) {
              return const Center(
                child: Text('لا توجد طلبات لمتجرك حالياً'),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                setState(() => loadOrders());
                await ordersFuture;
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  final status =
                      order['status']?.toString() ?? 'pending';

                  final options = statusOptions(status);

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
                            'الحالة: ${statusNames[status] ?? status}',
                            style: const TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'تاريخ الطلب: ${dateText(order['created_at'])}',
                          ),
                          const Divider(),
                          buildProducts(order['order_items']),
                          if (options.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: 'تغيير حالة الطلب',
                                border: OutlineInputBorder(),
                              ),
                              hint: const Text('اختر الإجراء'),
                              items: options,
                              onChanged: updating
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        updateOrderStatus(
                                          (order['id'] as num).toInt(),
                                          value,
                                        );
                                      }
                                    },
                            ),
                          ],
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
