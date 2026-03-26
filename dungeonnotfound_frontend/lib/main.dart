import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/game_provider.dart';
import 'screens/game_screen.dart';

void main() {
  runApp(const DNFApp());
}

class DNFApp extends StatelessWidget {
  const DNFApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GameProvider(),
      child: MaterialApp(
        title: '404 Dungeon Not Found',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF120C08),
          fontFamily: 'Georgia',
          colorScheme: ColorScheme.dark(
            primary: const Color(0xFFD4A843),
            surface: const Color(0xFF1E1209),
          ),
        ),
        home: const GameScreen(),
      ),
    );
  }
}