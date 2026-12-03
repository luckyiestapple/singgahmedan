import 'package:material_ui/material_ui.dart';

import 'screens/admin_dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/user_dashboard_screen.dart';
import 'services/api_service.dart';
import 'services/auth_session.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SinggahMedanApp());
}

class SinggahMedanApp extends StatefulWidget {
  const SinggahMedanApp({super.key});

  @override
  State<SinggahMedanApp> createState() => _SinggahMedanAppState();
}

class _SinggahMedanAppState extends State<SinggahMedanApp> {
  late final AuthSession _session;
  late final ApiService _apiService;

  @override
  void initState() {
    super.initState();
    _session = AuthSession();
    _apiService = ApiService(session: _session);
    _session.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        return MaterialApp(
          title: 'Singgah Medan',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF14534B),
              surface: const Color(0xFFF6F3EC),
            ),
            scaffoldBackgroundColor: const Color(0xFFF6F3EC),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFF14534B).withValues(alpha: 0.14),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFF14534B)
                      : const Color(0xFF6B7280),
                );
              }),
            ),
            useMaterial3: true,
          ),
          home: !_session.isInitialized
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : _session.isAuthenticated
              ? ((_session.user?.isAdmin ?? false)
                    ? AdminDashboardScreen(
                        session: _session,
                        apiService: _apiService,
                      )
                    : UserDashboardScreen(
                        session: _session,
                        apiService: _apiService,
                      ))
              : LoginScreen(session: _session, apiService: _apiService),
        );
      },
    );
  }
}
