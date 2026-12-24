
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'merchant_orders_screen.dart';

class SetPasswordScreen extends StatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  State<SetPasswordScreen> createState() =>
      _SetPasswordScreenState();
}

class _SetPasswordScreenState
    extends State<SetPasswordScreen> {
  final supabase = Supabase.instance.client;

  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool loading = false;
  bool obscure = true;
  String errorMessage = '';

  Future<void> savePassword() async {
    final password = passwordController.text;
    final confirm = confirmController.text;

    if (password.length < 8) {
      setState(() {
        errorMessage = 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
      });
      return;
    }

    if (password != confirm) {
      setState(() {
        errorMessage = 'كلمتا المرور غير متطابقتين';
      });
      return;
    }

    setState(() {
      loading = true;
      errorMessage = '';
    });

    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('انتهت صلاحية الرابط. اطلب رابطاً جديداً');
      }

      await supabase.auth.updateUser(
        UserAttributes(password: password),
      );

      final profile = await supabase
          .from('profiles')
          .select('role, store_id')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        throw Exception('لم يتم العثور على بيانات الحساب');
      }

      if (profile['role'] != 'merchant') {
        throw Exception('هذا الحساب ليس حساب تاجر');
      }

      if (profile['store_id'] == null) {
        throw Exception('الحساب غير مرتبط بمتجر');
      }

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MerchantOrdersScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage =
            e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تعيين كلمة المرور'),
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.lock_reset,
                  size: 75,
                  color: Colors.orange,
                ),
                const SizedBox(height: 20),
                const Text(
                  'مرحباً بك في درب',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text('أنشئ كلمة مرور جديدة لحساب التاجر'),
                const SizedBox(height: 30),
                TextField(
                  controller: passwordController,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'كلمة المرور الجديدة',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          obscure = !obscure;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmController,
                  obscureText: obscure,
                  decoration: const InputDecoration(
                    labelText: 'تأكيد كلمة المرور',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: loading ? null : savePassword,
                    child: loading
                        ? const CircularProgressIndicator()
                        : const Text('حفظ كلمة المرور'),
                  ),
                ),
                if (errorMessage.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    errorMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
