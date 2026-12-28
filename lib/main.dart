import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine/sound_manager.dart';
import 'engine/storage_service.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0F172A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Đọc dữ liệu offline (3 bộ bài, kiểu tháp, độ khó, âm lượng, full màn hình, thống kê)
  await StorageService.instance.init();
  StorageService.instance.applySystemUiMode();
  SoundManager.instance.init();

  runApp(const RoyaleLiteApp());
}

class RoyaleLiteApp extends StatelessWidget {
  const RoyaleLiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Royale Lite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
