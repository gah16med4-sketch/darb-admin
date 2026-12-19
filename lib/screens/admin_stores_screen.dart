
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

  final merchantNameController = TextEditingController();
  final merchantPhoneController = TextEditingController();
  final merchantEmailController = TextEditingController();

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
    merchantNameController.dispose();
    merchantPhoneController.dispose();
    merchantEmailController.dispose();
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
    if (!mounted) return;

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
      showMessage('تعذر تحديث المتجر: $e');
    }
  }

  Future<void> addStore(BuildContext dialogContext) async {
    final name = nameController.text.trim();
    final category = categoryController.text.trim();
    final fee = double.tryParse(feeController.text.trim());

    final merchantName = merchantNameController.text.trim();
    final merchantPhone = merchantPhoneController.text.trim();
    final merchantEmail =
        merchantEmailController.text.trim().toLowerCase();

    if (name.isEmpty || category.isEmpty) {
      showMessage('يرجى إدخال اسم المتجر والتصنيف');
      return;
    }

    if (fee == null || fee < 0) {
      showMessage('يرجى إدخال رسوم توصيل صحيحة');
      return;
    }

    if (merchantName.isEmpty ||
        merchantPhone.isEmpty ||
        merchantEmail.isEmpty) {
      showMessage('يرجى إدخال بيانات التاجر كاملة');
      return;
    }

    if (!merchantEmail.contains('@') ||
        !merchantEmail.contains('.')) {
      showMessage('البريد الإلكتروني غير صحيح');
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      // أولاً: إضافة المتجر
      final storeResult = await supabase.rpc(
        'admin_add_store',
        params: {
          'p_name': name,
          'p_category': category,
          'p_delivery_fee': fee,
          'p_is_active': newStoreActive,
        },
      );

      final storeId = (storeResult as num).toInt();

      // ثانياً: إرسال دعوة التاجر من خلال rapid-function
      final response = await supabase.functions.invoke(
        'rapid-function',
        body: {
          'full_name': merchantName,
          'phone': merchantPhone,
          'email': merchantEmail,
          'store_id': storeId,
        },
      );

      if (response.status < 200 ||
          response.status >= 300) {
        throw Exception(
          'فشل إرسال دعوة التاجر: ${response.data}',
        );
      }

      final responseData = response.data;

      if (responseData is! Map ||
          responseData['success'] != true) {
        throw Exception(
          responseData is Map
              ? responseData['error'] ?? 'لم يتم تأكيد إنشاء حساب التاجر'
              : 'استجابة غير صحيحة من الخادم',
        );
      }

      if (!mounted) return;

      Navigator.pop(dialogContext);

      nameController.clear();
      categoryController.clear();
      feeController.clear();
      merchantNameController.clear();
      merchantPhoneController.clear();
      merchantEmailController.clear();

      setState(() {
        saving = false;
        newStoreActive = true;
        storesFuture = loadStores();
      });

      showMessage(
        'تم إنشاء المتجر وإرسال دعوة التاجر إلى بريده الإلكتروني',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        saving = false;
        storesFuture = loadStores();
      });

      showMessage(
        'تعذرت إكمال العملية: $e\n'
        'قد يكون المتجر قد أُضيف بالفعل. تحقق منه قبل إعادة المحاولة.',
      );
    }
  }

  void openAddStoreDialog() {
    nameController.clear();
    categoryController.clear();
    feeController.text = '0';

    merchantNameController.clear();
    merchantPhoneController.clear();
    merchantEmailController.clear();

    newStoreActive = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('إضافة متجر وتاجر جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'بيانات المتجر',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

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

                    const Divider(height: 28),

                    const Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'بيانات التاجر المسؤول',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: merchantNameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم التاجر',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: merchantEmailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'البريد الإلكتروني للتاجر',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: merchantPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'رقم هاتف التاجر',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.phone),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'ستصل دعوة إلى بريد التاجر ليحدد كلمة مروره بنفسه.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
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
                      : const Text('حفظ المتجر والتاجر'),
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
