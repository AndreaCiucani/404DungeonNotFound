import 'package:flutter/material.dart';
import '../../theme/dnf_theme.dart';
import '../../widgets/chat_panel.dart';
import '../../widgets/character_panel.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DNFTheme.background,
      body: Container(
        decoration: const BoxDecoration(
          // Texture scura di sfondo
          color: DNFTheme.background,
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              // Chat - 65%
              const Expanded(
                flex: 65,
                child: ChatPanel(),
              ),
              const SizedBox(width: 10),
              // Character Panel - 35%
              const Expanded(
                flex: 35,
                child: CharacterPanel(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}