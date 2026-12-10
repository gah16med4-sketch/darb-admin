
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminStoresScreen extends StatefulWidget {
  const AdminStoresScreen({super.key});

  @override
  State<AdminStoresScreen> createState() => _AdminStoresScreenState();
}

class _AdminStoresScreenState extends State<AdminStoresScreen> {
  final supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> loadStores() async {
    final result = await supabase
        .from('stores')
        .select()
        .order('id');

    return List<Map<String, dynamic>>.from(result);
  }

  Future<void> toggleStore(
    int storeId,
    bool currentStatus,
  ) async {
    try {
      await supabase.rpc(
        'admin_toggle_store',
        params: {
          'target_store_id': storeId,
          'new_status': !currentStatus,
        },
      );

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تحديث حالة المتجر'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لم يتم تحديث المتجر. نحتاج تجهيز الصلاحيات أولاً.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة المتاجر'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: loadStores(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('تعذر تحميل المتاجر'),
            );
          }

          final stores = snapshot.data ?? [];

          if (stores.isEmpty) {
            return const Center(
              child: Text('لا توجد متاجر حالياً'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: stores.length,
            itemBuilder: (context, index) {
              final store = stores[index];

              final id = store['id'] as int;
              final active = store['is_active'] == true;

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.orange,
                    child: Icon(
                      Icons.store,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(store['name'] ?? ''),
                  subtitle: Text(
                    '${store['category'] ?? ''}\n'
                    'رقم المتجر: $id\n'
                    'رسوم التوصيل: ${store['delivery_fee'] ?? 0}',
                  ),
                  isThreeLine: true,
                  trailing: Switch(
                    value: active,
                    activeThumbColor: Colors.orange,
                    onChanged: (_) {
                      toggleStore(id, active);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
