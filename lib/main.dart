
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:app_links/app_links.dart';

import 'screens/admin_login_screen.dart';
import 'screens/set_password_screen.dart';

final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

class DarbAdminApp extends StatefulWidget {
  const DarbAdminApp({super.key});

  @override
  State<DarbAdminApp> createState() => _DarbAdminAppState();
}

class _DarbAdminAppState extends State<DarbAdminApp> {
  final AppLinks appLinks = AppLinks();
  StreamSubscription<Uri>? subscription;

  bool passwordRecovery = false;

  @override
  void initState() {
    super.initState();
    listenToLinks();
  }

  void listenToLinks() {
    subscription = appLinks.uriLinkStream.listen(
      (uri) async {
        await handleLink(uri);
      },
      onError: (error) {
        debugPrint('Deep link error: $error');
      },
    );
  }

  Future<void> handleLink(Uri uri) async {
    if (uri.scheme != 'com.darb.admin' ||
        uri.host != 'auth-callback') {
      return;
    }

    final fragment = Uri.splitQueryString(
      uri.fragment,
    );

    final error = fragment['error_description'] ??
        uri.queryParameters['error_description'];

    if (error != null) {
      debugPrint('Authentication error: $error');
      return;
    }

    final accessToken = fragment['access_token'];
    final refreshToken = fragment['refresh_token'];

    if (accessToken != null && refreshToken != null) {
      try {
        await Supabase.instance.client.auth.setSession(
          refreshToken,
        );
      } catch (e) {
        debugPrint('Session error: $e');
        return;
      }
    }

    final event = fragment['type'] ??
        uri.queryParameters['type'];

    if (event == 'recovery' ||
        uri.queryParameters['type'] == 'recovery') {
      if (!mounted) return;

      setState(() {
        passwordRecovery = true;
      });

      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const SetPasswordScreen(),
        ),
        (route) => false,
      );
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'درب الإدارة',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orange,
        ),
        useMaterial3: true,
      ),
      home: passwordRecovery
          ? const SetPasswordScreen()
          : const AdminLoginScreen(),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://mahguiafcsmrqtsxrdwl.supabase.co',
    anonKey: 'sb_publishable_LHlfSznZ_ROZ0fxx1F0-Zg_OBXbh5DU',
    authOptions: const FlutterAuthClientOptions(
      detectSessionInUri: false,
    ),
  );

  runApp(const DarbAdminApp());
}
