import 'package:material_ui/material_ui.dart'
    hide GlobalWidgetsLocalizations, GlobalCupertinoLocalizations;
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'core/app_controller.dart';
import 'presentation/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initialize();
  runApp(ChangeNotifierProvider.value(
      value: controller, child: const FlightMilesApp()));
}

class FlightMilesApp extends StatelessWidget {
  const FlightMilesApp({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppController>();
    const seed = Color(0xFF1769AA);
    return MaterialApp(
        title: 'FlightMiles Intelligence',
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        debugShowCheckedModeBanner: false,
        themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
        theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: seed),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF4F7FB)),
        darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
                seedColor: seed, brightness: Brightness.dark),
            useMaterial3: true),
        home: const HomeScreen());
  }
}
