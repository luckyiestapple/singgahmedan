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
          title: 'SinggahMedan - App 2',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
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
