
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
  bool handlingLink = false;
  final Set<String> handledLinks = {};

  @override
  void initState() {
    super.initState();
    listenToLinks();
  }

  Future<void> listenToLinks() async {
    subscription = appLinks.uriLinkStream.listen(
      (uri) {
        handleLink(uri);
      },
      onError: (error) {
        debugPrint('Deep link error: $error');
      },
    );

    try {
      final initialUri = await appLinks.getInitialLink();

      if (initialUri != null) {
        await handleLink(initialUri);
      }
    } catch (e) {
      debugPrint('Initial link error: $e');
    }
  }

  Future<void> handleLink(Uri uri) async {
    if (uri.scheme != 'com.darb.admin' ||
        uri.host != 'auth-callback') {
      return;
    }

    if (handlingLink || handledLinks.contains(uri.toString())) {
      return;
    }

    handlingLink = true;
    handledLinks.add(uri.toString());

    try {
      Map<String, String> fragment = {};

      if (uri.fragment.isNotEmpty) {
        fragment = Uri.splitQueryString(uri.fragment);
      }

      final type = uri.queryParameters['type'] ??
          fragment['type'];

      final error = uri.queryParameters['error_description'] ??
          fragment['error_description'];

      if (error != null) {
        debugPrint('Authentication error: $error');
        return;
      }

      final hasCode =
          uri.queryParameters.containsKey('code');

      final hasTokens =
          fragment.containsKey('access_token') &&
          fragment.containsKey('refresh_token');

      if (!hasCode && !hasTokens) {
        debugPrint('No authentication code or tokens found.');
        return;
      }

      final response = await Supabase.instance.client.auth
          .getSessionFromUrl(uri);

      if (response.session == null) {
        debugPrint('No session received.');
        return;
      }

      if (type == 'recovery') {
        if (!mounted) return;

        setState(() {
          passwordRecovery = true;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => const SetPasswordScreen(),
            ),
            (route) => false,
          );
        });
      }
    } catch (e) {
      debugPrint('Recovery link error: $e');
    } finally {
      handlingLink = false;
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
      acceptImplicitTokens: true,
    ),
  );

  runApp(const DarbAdminApp());
}
