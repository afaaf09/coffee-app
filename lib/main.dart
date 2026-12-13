import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'auth_profiles/controllers/auth_controller.dart';
import 'auth_profiles/auth_gate.dart';
import 'comparison_search/controllers/comparison_controller.dart';
import "themes/app_theme.dart";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const CoffeeApp());
}

class CoffeeApp extends StatelessWidget {
  const CoffeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
      ChangeNotifierProvider(create: (_) => AuthController()),
      ChangeNotifierProxyProvider<AuthController, ComparisonController>(
        create: (_) => ComparisonController(),
        update: (_, auth, comparison) => comparison!..setUser(auth.uid),
      ),
      ],
      child: MaterialApp(
        title: 'Cafévia',
        theme: AppTheme.lightTheme, 
        debugShowCheckedModeBanner: false,
        home: const AuthGate(),
      ),
    );
  }
}

