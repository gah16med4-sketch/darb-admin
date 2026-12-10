
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() =>
      _AdminProductsScreenState();
}

class _AdminProductsScreenState
    extends State<AdminProductsScreen> {
  final supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> loadProducts() async {
    final result = await supabase
        .from('products')
        .select('id, name, price, store_id, is_available')
        .order('id');

    return List<Map<String, dynamic>>.from(result);
  }

  Future<Map<int, String>> loadStores() async {
    final result = await supabase
        .from('stores')
        .select('id, name');

    return {
      for (final store in result)
        store['id'] as int: store['name'] as String,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة المنتجات'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder(
        future: Future.wait([
          loadProducts(),
          loadStores(),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('تعذر تحميل المنتجات'),
            );
          }

          final products =
              snapshot.data![0] as List<Map<String, dynamic>>;

          final stores =
              snapshot.data![1] as Map<int, String>;

          if (products.isEmpty) {
            return const Center(
              child: Text('لا توجد منتجات حالياً'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              final storeId = product['store_id'] as int;

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.orange,
                    child: Icon(
                      Icons.inventory_2,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(product['name'] ?? ''),
                  subtitle: Text(
                    'السعر: ${product['price']} شيكل\n'
                    'المتجر: ${stores[storeId] ?? 'غير معروف'}\n'
                    'الحالة: ${product['is_available'] == true ? 'متوفر' : 'غير متوفر'}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
