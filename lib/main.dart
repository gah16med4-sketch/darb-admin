
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/admin_login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://mahguiafcsmrqtsxrdwl.supabase.co',
    anonKey: 'sb_publishable_LHlfSznZ_ROZ0fxx1F0-Zg_OBXbh5DU',
    authOptions: const FlutterAuthClientOptions(
      acceptImplicitTokens: true,
    ),
  );

  runApp(const DarbAdminApp());
}

class DarbAdminApp extends StatelessWidget {
  const DarbAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'درب الإدارة',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orange,
        ),
        useMaterial3: true,
      ),
      home: const AdminLoginScreen(),
    );
  }
}
