import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/ide_home_screen.dart';
import 'theme/forge_theme.dart';
import 'widgets/twist_splash_screen.dart';

final AudioPlayer _introPlayer = AudioPlayer();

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
      home: Tw1sTSplashScreen(
        logoAssetPath: 'assets/twist-logo-web.png',
        nextScreen: const IdeHomeScreen(),
        onStartAudio: () {
          _introPlayer.play(AssetSource('twist_intro_audio.wav'));
        },
        onStopAudio: () {
          _introPlayer.stop();
        },
      ),
    );
  }
}
