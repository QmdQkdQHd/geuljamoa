import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/start_screen.dart';
import 'services/settings_manager.dart';
import 'theme/game_palette.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final shortestSide = view.display.size.shortestSide / view.devicePixelRatio;
  final allowedOrientations = shortestSide >= 600
      ? const [
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]
      : const [
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ];
  await SystemChrome.setPreferredOrientations(allowedOrientations);

  // 💡 앱 화면부터 즉시 실행 (DB 실패로 튕기는 현상 차단)
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: SettingsManager.instance,
      builder: (context, _) => MaterialApp(
        title: '글자모아',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: GamePalette.felt),
          useMaterial3: true,
        ),
        builder: (context, child) {
          final mediaQueryData = MediaQuery.of(context);
          final effectiveScale = mediaQueryData.textScaler
              .scale(SettingsManager.instance.fontSizeScale)
              .clamp(0.85, 1.625);
          return MediaQuery(
            data: mediaQueryData.copyWith(
              textScaler: TextScaler.linear(effectiveScale),
            ),
            child: child!,
          );
        },
        home: const StartScreen(),
      ),
    );
  }
}
