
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

  // تحميل المتاجر
  Future<List<Map<String, dynamic>>> loadStores() async {
    final result = await supabase
        .from('stores')
        .select()
        .order('id');

    return List<Map<String, dynamic>>.from(result);
  }

  void refreshStores() {
    if (!mounted) return;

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

  // تفعيل أو إيقاف متجر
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

      refreshStores();
      showMessage('تم تحديث حالة المتجر');
    } catch (e) {
      showMessage('تعذر تحديث المتجر: $e');
    }
  }

  // التحقق من بيانات التاجر
  String? validateMerchantData() {
    final merchantName = merchantNameController.text.trim();
    final merchantPhone = merchantPhoneController.text.trim();
    final merchantEmail =
        merchantEmailController.text.trim().toLowerCase();

    if (merchantName.isEmpty ||
        merchantPhone.isEmpty ||
        merchantEmail.isEmpty) {
      return 'يرجى إدخال بيانات التاجر كاملة';
    }

    if (!merchantEmail.contains('@') ||
        !merchantEmail.contains('.')) {
      return 'البريد الإلكتروني غير صحيح';
    }

    return null;
  }

  // إرسال دعوة التاجر وربطه بالمتجر
  Future<void> sendMerchantInvitation(int storeId) async {
    final merchantName = merchantNameController.text.trim();
    final merchantPhone = merchantPhoneController.text.trim();
    final merchantEmail =
        merchantEmailController.text.trim().toLowerCase();

    final response = await supabase.functions.invoke(
      'rapid-function',
      body: {
        'full_name': merchantName,
        'phone': merchantPhone,
        'email': merchantEmail,
        'store_id': storeId,
      },
    );

    final data = response.data;

    if (response.status < 200 || response.status >= 300) {
      throw Exception('فشل إرسال الدعوة: $data');
    }

    if (data is! Map || data['success'] != true) {
      throw Exception(
        data is Map
            ? data['error'] ?? 'لم يتم تأكيد ربط التاجر'
            : 'استجابة غير صحيحة من الخادم',
      );
    }
  }

  // إضافة متجر جديد مع تاجر
  Future<void> addStore(
    BuildContext dialogContext,
    void Function(void Function()) setDialogState,
  ) async {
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

    final validationError = validateMerchantData();

    if (validationError != null) {
      showMessage(validationError);
      return;
    }

    setDialogState(() {});

    try {
      // إنشاء المتجر
      final storeResult = await supabase.rpc(
        'admin_add_store',
        params: {
          'p_name': name,
          'p_category': category,
          'p_delivery_fee': fee,
          'p_is_active': newStoreActive,
        },
      );

      if (storeResult == null) {
        throw Exception('لم يتم إرجاع رقم المتجر الجديد');
      }

      final storeId = (storeResult as num).toInt();

      // إرسال دعوة التاجر
      await sendMerchantInvitation(storeId);

      if (!mounted) return;

      Navigator.pop(dialogContext);

      nameController.clear();
      categoryController.clear();
      feeController.clear();
      merchantNameController.clear();
      merchantPhoneController.clear();
      merchantEmailController.clear();

      setState(() {
        newStoreActive = true;
        storesFuture = loadStores();
      });

      showMessage(
        'تم إنشاء المتجر وإرسال دعوة التاجر إلى بريده الإلكتروني',
      );
    } catch (e) {
      if (mounted) {
        setDialogState(() {});
        refreshStores();
        showMessage('تعذرت إكمال العملية: $e');
      }
    }
  }

  // ربط تاجر بمتجر موجود
  Future<void> linkMerchant(
    BuildContext dialogContext,
    int storeId,
    void Function(void Function()) setDialogState,
  ) async {
    final validationError = validateMerchantData();

    if (validationError != null) {
      showMessage(validationError);
      return;
    }

    setDialogState(() {});

    try {
      await sendMerchantInvitation(storeId);

      if (!mounted) return;

      Navigator.pop(dialogContext);

      merchantNameController.clear();
      merchantPhoneController.clear();
      merchantEmailController.clear();

      showMessage(
        'تم ربط التاجر وإرسال دعوة البريد الإلكتروني',
      );
    } catch (e) {
      if (mounted) {
        setDialogState(() {});
        showMessage('تعذر ربط التاجر: $e');
      }
    }
  }

  // نافذة ربط تاجر بمتجر موجود
  void openLinkMerchantDialog(
    List<Map<String, dynamic>> stores,
  ) {
    final activeStores = stores
        .where((store) => store['is_active'] == true)
        .toList();

    if (activeStores.isEmpty) {
      showMessage('لا توجد متاجر نشطة لربط تاجر بها');
      return;
    }

    int selectedStoreId =
        (activeStores.first['id'] as num).toInt();

    merchantNameController.clear();
    merchantPhoneController.clear();
    merchantEmailController.clear();

    bool dialogSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final selectedStore = activeStores.firstWhere(
              (store) =>
                  (store['id'] as num).toInt() == selectedStoreId,
            );

            return AlertDialog(
              title: const Text('ربط تاجر بمتجر موجود'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      value: selectedStoreId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'اختر المتجر',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.store),
                      ),
                      items: activeStores.map((store) {
                        final id = (store['id'] as num).toInt();

                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(
                            '${store['name']} - رقم $id',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: dialogSaving
                          ? null
                          : (value) {
                              if (value == null) return;

                              setDialogState(() {
                                selectedStoreId = value;
                              });
                            },
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'المتجر المختار: ${selectedStore['name']}',
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const Divider(height: 28),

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
                  onPressed: dialogSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: dialogSaving
                      ? null
                      : () async {
                          setDialogState(() {
                            dialogSaving = true;
                          });

                          await linkMerchant(
                            dialogContext,
                            selectedStoreId,
                            (callback) {
                              if (dialogContext.mounted) {
                                setDialogState(callback);
                              }
                            },
                          );

                          if (dialogContext.mounted) {
                            setDialogState(() {
                              dialogSaving = false;
                            });
                          }
                        },
                  child: dialogSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('ربط التاجر وإرسال الدعوة'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // نافذة إضافة متجر جديد
  void openAddStoreDialog() {
    nameController.clear();
    categoryController.clear();
    feeController.text = '0';

    merchantNameController.clear();
    merchantPhoneController.clear();
    merchantEmailController.clear();

    newStoreActive = true;

    bool dialogSaving = false;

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
                  onPressed: dialogSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: dialogSaving
                      ? null
                      : () async {
                          final error = validateMerchantData();

                          if (nameController.text.trim().isEmpty ||
                              categoryController.text.trim().isEmpty) {
                            showMessage(
                              'يرجى إدخال اسم المتجر والتصنيف',
                            );
                            return;
                          }

                          final fee = double.tryParse(
                            feeController.text.trim(),
                          );

                          if (fee == null || fee < 0) {
                            showMessage(
                              'يرجى إدخال رسوم توصيل صحيحة',
                            );
                            return;
                          }

                          if (error != null) {
                            showMessage(error);
                            return;
                          }

                          setDialogState(() {
                            dialogSaving = true;
                          });

                          await addStore(
                            dialogContext,
                            (callback) {
                              if (dialogContext.mounted) {
                                setDialogState(callback);
                              }
                            },
                          );

                          if (dialogContext.mounted) {
                            setDialogState(() {
                              dialogSaving = false;
                            });
                          }
                        },
                  child: dialogSaving
                      ? const SizedBox(
                          w
