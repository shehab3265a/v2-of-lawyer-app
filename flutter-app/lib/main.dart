import 'package:flutter/material.dart';
import 'config/api_config.dart';
import 'models/models.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.load();
  runApp(const LawyerOfficeApp());
}

class LawyerOfficeApp extends StatefulWidget {
  const LawyerOfficeApp({super.key});

  @override
  State<LawyerOfficeApp> createState() => _LawyerOfficeAppState();
}

class _LawyerOfficeAppState extends State<LawyerOfficeApp> {
  LawyerProfile? _profile;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final token = await ApiService.getToken();
    if (token != null) {
      try {
        final fresh = await ApiService.getMe();
        if (!mounted) return;
        setState(() {
          _profile = fresh;
          _ready = true;
        });
        return;
      } catch (e) {
        if (e is ApiException && e.statusCode == 401) {
          await ApiService.clearSession();
        } else {
          final cached = await ApiService.loadCachedProfile();
          if (cached != null && mounted) {
            setState(() {
              _profile = cached;
              _ready = true;
            });
            return;
          }
        }
      }
    }
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'إدارة مكتب المحاماة',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF173B57),
          primary: const Color(0xFF173B57),
          secondary: const Color(0xFFC9A24B),
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: !_ready
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _profile != null
              ? DashboardScreen(
                  profile: _profile!,
                  onProfileUpdated: (next) => setState(() => _profile = next),
                  onLogout: () => setState(() => _profile = null),
                )
              : LoginScreen(
                  onAuthenticated: (next) => setState(() => _profile = next),
                ),
    );
  }
}
