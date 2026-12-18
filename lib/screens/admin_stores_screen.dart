
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminStoresScreen extends StatefulWidget {
  const AdminStoresScreen({super.key});

  @override
  State<AdminStoresScreen> createState() =>
      _AdminStoresScreenState();
}

class _AdminStoresScreenState extends State<AdminStoresScreen> {
  final supabase = Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> storesFuture;

  final nameController = TextEditingController();
  final categoryController = TextEditingController();
  final feeController = TextEditingController();

  bool newStoreActive = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    storesFuture = loadStores();
  }

  @override
  void dispose() {
    nameController.dispose();
    categoryController.dispose();
    feeController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> loadStores() async {
    final result = await supabase
        .from('stores')
        .select()
        .order('id');

    return List<Map<String, dynamic>>.from(result);
  }

  void refreshStores() {
    setState(() {
      storesFuture = loadStores();
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

      refreshStores();
      showMessage('تم تحديث حالة المتجر');
    } catch (e) {
      if (!mounted) return;

      showMessage('تعذر تحديث المتجر: $e');
    }
  }

  Future<void> addStore(BuildContext dialogContext) async {
    final name = nameController.text.trim();
    final category = categoryController.text.trim();
    final fee = double.tryParse(feeController.text.trim());

    if (name.isEmpty || category.isEmpty) {
      showMessage('يرجى إدخال اسم المتجر والتصنيف');
      return;
    }

    if (fee == null || fee < 0) {
      showMessage('يرجى إدخال رسوم توصيل صحيحة');
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      await supabase.from('stores').insert({
        'name': name,
        'category': category,
        'delivery_fee': fee,
        'is_active': newStoreActive,
      });

      if (!mounted) return;

      Navigator.pop(dialogContext);

      nameController.clear();
      categoryController.clear();
      feeController.clear();

      setState(() {
        saving = false;
        newStoreActive = true;
        storesFuture = loadStores();
      });

      showMessage('تمت إضافة المتجر بنجاح');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        saving = false;
      });

      showMessage('تعذرت إضافة المتجر: $e');
    }
  }

  void openAddStoreDialog() {
    nameController.clear();
    categoryController.clear();
    feeController.text = '0';

    newStoreActive = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('إضافة متجر جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المتجر',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.store),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: categoryController,
                      decoration: const InputDecoration(
                        labelText: 'تصنيف المتجر',
                        hintText: 'مثلاً: سوبر ماركت',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.category),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: feeController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'رسوم التوصيل',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.delivery_dining),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('تفعيل المتجر'),
                      value: newStoreActive,
                      activeThumbColor: Colors.orange,
                      onChanged: (value) {
                        setDialogState(() {
                          newStoreActive = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () => addStore(dialogContext),
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('حفظ المتجر'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة المتاجر'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openAddStoreDialog,
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة متجر'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: storesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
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

              final id = (store['id'] as num).toInt();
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
