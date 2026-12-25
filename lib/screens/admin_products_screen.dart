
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

  late Future<List<Map<String, dynamic>>> productsFuture;
  late Future<List<Map<String, dynamic>>> storesFuture;

  @override
  void initState() {
    super.initState();
    refreshData();
  }

  void refreshData() {
    productsFuture = loadProducts();
    storesFuture = loadStores();
  }

  Future<List<Map<String, dynamic>>> loadProducts() async {
    final result = await supabase
        .from('products')
        .select(
          'id, name, price, store_id, image_url, is_available',
        )
        .order('id');

    return List<Map<String, dynamic>>.from(result);
  }

  // تحميل جميع المتاجر مباشرة من قاعدة البيانات
  // لذلك ستظهر المتاجر الجديدة تلقائياً.
  Future<List<Map<String, dynamic>>> loadStores() async {
    final result = await supabase
        .from('stores')
        .select('id, name')
        .order('name');

    return List<Map<String, dynamic>>.from(result);
  }

  Future<void> showProductDialog({
    Map<String, dynamic>? product,
  }) async {
    final editing = product != null;

    final nameController = TextEditingController(
      text: editing ? product['name'] ?? '' : '',
    );

    final priceController = TextEditingController(
      text: editing ? product['price'].toString() : '',
    );

    final imageController = TextEditingController(
      text: editing ? product['image_url'] ?? '' : '',
    );

    int? selectedStoreId = editing
        ? (product['store_id'] as num).toInt()
        : null;

    bool available =
        editing ? product['is_available'] == true : true;

    // تحديث قائمة المتاجر في كل مرة نفتح فيها نافذة الإضافة.
    List<Map<String, dynamic>> stores = [];

    try {
      stores = await loadStores();
    } catch (e) {
      nameController.dispose();
      priceController.dispose();
      imageController.dispose();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تحميل المتاجر: $e'),
        ),
      );
      return;
    }

    if (!mounted) return;

    if (stores.isEmpty) {
      nameController.dispose();
      priceController.dispose();
      imageController.dispose();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب إضافة متجر أولاً'),
        ),
      );
      return;
    }

    if (!editing) {
      selectedStoreId = (stores.first['id'] as num).toInt();
    }

    if (editing &&
        !stores.any(
          (store) =>
              (store['id'] as num).toInt() == selectedStoreId,
        )) {
      stores.add({
        'id': selectedStoreId,
        'name': 'المتجر المرتبط بالمنتج',
      });
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                editing ? 'تعديل المنتج' : 'إضافة منتج جديد',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!editing)
                      DropdownButtonFormField<int>(
                        value: selectedStoreId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'اختر المتجر',
                          border: OutlineInputBorder(),
                        ),
                        items: stores.map((store) {
                          final id =
                              (store['id'] as num).toInt();

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              store['name']?.toString() ?? '',
                            ),
                          );
                        }).toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedStoreId = value;
                                });
                              },
                      ),

                    if (!editing)
                      const SizedBox(height: 14),

                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المنتج',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'السعر بالشيكل',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: imageController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'رابط صورة المنتج',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 10),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('المنتج متوفر'),
                      value: available,
                      activeThumbColor: Colors.orange,
                      onChanged: saving
                          ? null
                          : (value) {
                              setDialogState(() {
                                available = value;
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
                  onPressed: saving
                      ? null
                      : () async {
                          final name =
                              nameController.text.trim();

                          final price = double.tryParse(
                            priceController.text.trim(),
                          );

                          if (name.isEmpty ||
                              price == null ||
                              price < 0 ||
                              selectedStoreId == null) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'أدخل اسم المنتج وسعراً صحيحاً واختر المتجر',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            if (editing) {
                              await supabase.rpc(
                                'admin_update_product',
                                params: {
                                  'target_product_id':
                                      product['id'],
                                  'new_name': name,
                                  'new_price': price,
                                  'new_image_url':
                                      imageController.text.trim().isEmpty
                                          ? null
                                          : imageController.text.trim(),
                                  'new_is_available': available,
                                },
                              );
                            } else {
                              await supabase.rpc(
                                'admin_add_product',
                                params: {
                                  'target_store_id':
                                      selectedStoreId,
                                  'product_name': name,
                                  'product_price': price,
                                  'product_image_url':
                                      imageController.text.trim().isEmpty
                                          ? null
                                          : imageController.text.trim(),
                                },
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            setState(() {
                              refreshData();
                            });

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  editing
                                      ? 'تم تعديل المنتج بنجاح'
                                      : 'تمت إضافة المنتج بنجاح',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تعذر حفظ المنتج: $e',
                                ),
                              ),
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          editing ? 'حفظ التعديل' : 'إضافة',
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    priceController.dispose();
    imageController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة المنتجات'),
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() {
                  refreshData();
                });
              },
            ),
          ],
        ),

        floatingActionButton:
            FloatingActionButton.extended(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          onPressed: () => showProductDialog(),
          icon: const Icon(Icons.add),
          label: const Text('إضافة منتج'),
        ),

        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: productsFuture,
          builder: (context, productSnapshot) {
            if (productSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (productSnapshot.hasError) {
              return const Center(
                child: Text('تعذر تحميل المنتجات'),
              );
            }

            final products = productSnapshot.data ?? [];

            return FutureBuilder<List<Map<String, dynamic>>>(
              future: storesFuture,
              builder: (context, storeSnapshot) {
                if (storeSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (storeSnapshot.hasError) {
                  return const Center(
                    child: Text('تعذر تحميل المتاجر'),
                  );
                }

                final stores = storeSnapshot.data ?? [];

                final Map<int, String> storeNames = {
                  for (final store in stores)
                    (store['id'] as num).toInt():
                        store['name']?.toString() ?? '',
                };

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

                    final storeId =
                        (product['store_id'] as num).toInt();

                    final imageUrl =
                        product['image_url']?.toString() ?? '';

                    return Card(
                      margin:
                          const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: imageUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(8),
                                child: Image.network(
                                  imageUrl,
                                  width: 55,
                                  height: 55,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (context, error, stack) =>
                                          const Icon(
                                    Icons.inventory_2,
                                    color: Colors.orange,
                                    size: 40,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.inventory_2,
                                color: Colors.orange,
                                size: 40,
                              ),

                        title: Text(
                          product['name']?.toString() ?? '',
                        ),

                        subtitle: Text(
                          'السعر: ${product['price']} شيكل\n'
                          'المتجر: ${storeNames[storeId] ?? 'غير معروف'}\n'
                          'الحالة: ${product['is_available'] == true ? 'متوفر' : 'غير متوفر'}',
                        ),

                        isThreeLine: true,

                        trailing: IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: Colors.orange,
                          ),
                          onPressed: () {
                            showProductDialog(
                              product: product,
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
