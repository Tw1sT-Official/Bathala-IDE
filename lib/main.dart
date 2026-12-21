import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/ide_home_screen.dart';
import 'theme/forge_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const ForgeIdeApp());
}

class ForgeIdeApp extends StatelessWidget {
  const ForgeIdeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bathala IDE',
      debugShowCheckedModeBanner: false,
      theme: ForgeTheme.buildTheme(),
      home: const IdeHomeScreen(),
    );
  }
}
