import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/chat_message.dart';
import '../../providers/game_provider.dart';
import '../../services/llm_service.dart';
import '../../theme/dnf_theme.dart';

class ChatPanel extends StatefulWidget {
  const ChatPanel({super.key});

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final LLMService _llmService = LLMService();
  bool _showPartySelector = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final provider = context.read<GameProvider>();
    final selectedChar = provider.selectedCharacter;

    _controller.clear();
    provider.addPlayerMessage(text, selectedChar.id);
    provider.setLoading(true);
    _scrollToBottom();

    final partyContext = provider.buildPartyContext();
    final response = await _llmService.sendMessage(text, partyContext: partyContext);
    
    provider.addMasterMessage(response);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, provider, _) {
        // Scroll when new messages arrive
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients &&
              _scrollController.position.pixels >
                  _scrollController.position.maxScrollExtent - 200) {
            _scrollToBottom();
          }
        });

        return Container(
          decoration: DNFTheme.panelDecoration,
          child: Column(
            children: [
              // Header
              _buildHeader(provider),
              const Divider(color: DNFTheme.borderDark, height: 1),
              // Messaggi
              Expanded(
                child: provider.messages.isEmpty
                    ? _buildWelcomeScreen(provider)
                    : _buildMessageList(provider),
              ),
              const Divider(color: DNFTheme.borderDark, height: 1),
              // Input
              _buildInputArea(provider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(GameProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Text('💬', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          const Text(
            'Sessione di Gioco',
            style: TextStyle(
              color: DNFTheme.textGold,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          // XP button
          _HeaderButton(
            label: '✨ XP',
            onTap: () => _showXpDialog(context, provider),
          ),
          const SizedBox(width: 6),
          // Nuova sessione
          _HeaderButton(
            label: '🔄 Nuova',
            onTap: () {
              _llmService.clearHistory();
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  backgroundColor: DNFTheme.cardBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: DNFTheme.borderGold),
                  ),
                  title: const Text('Nuova Sessione', style: TextStyle(color: DNFTheme.textGold)),
                  content: const Text(
                    'Vuoi iniziare una nuova avventura? La storia attuale andrà persa.',
                    style: TextStyle(color: DNFTheme.textPrimary),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annulla', style: TextStyle(color: DNFTheme.textSecondary)),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // Messaggio di apertura
                        provider.addMasterMessage(
                          '📖 *Una nuova avventura ha inizio...*\n\nIl vento porta con sé l\'odore di avventura e pericolo. Il vostro party si ritrova all\'ingresso di una nuova sfida. Cosa farete?',
                        );
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: DNFTheme.accentRed),
                      child: const Text('Nuova Avventura', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeScreen(GameProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚔️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            const Text(
              '404 Dungeon Not Found',
              style: TextStyle(
                color: DNFTheme.textGold,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Il Dungeon Master attende la vostra azione...',
              style: TextStyle(color: DNFTheme.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _StartButton(
              label: '🎲 Inizia l\'Avventura',
              onTap: () async {
                provider.setLoading(true);
                final response = await _llmService.sendMessage(
                  'Benvenuti! Inizia una nuova campagna di D&D. Presenta il setting iniziale, descrivi l\'ambientazione e dai al party la loro prima missione o sfida. Sii epico e coinvolgente!',
                );
                provider.addMasterMessage(response);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageList(GameProvider provider) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: provider.messages.length,
      itemBuilder: (_, i) {
        final msg = provider.messages[i];
        return _ChatBubble(message: msg);
      },
    );
  }

  Widget _buildInputArea(GameProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          // Character selector sopra l'input
          _buildCharacterSelector(provider),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: !provider.isLoading,
                  style: const TextStyle(color: DNFTheme.textPrimary, fontSize: 13),
                  maxLines: null,
                  onSubmitted: (_) => !provider.isLoading ? _sendMessage() : null,
                  decoration: InputDecoration(
                    hintText: 'Cosa fa il tuo personaggio?',
                    hintStyle: const TextStyle(color: DNFTheme.textMuted, fontSize: 12),
                    filled: true,
                    fillColor: DNFTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: DNFTheme.borderDark),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: DNFTheme.borderDark),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: DNFTheme.borderGold, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: provider.isLoading ? null : _sendMessage,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: provider.isLoading
                        ? DNFTheme.borderDark
                        : DNFTheme.buttonRed,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: provider.isLoading
                          ? DNFTheme.borderDark
                          : DNFTheme.accentRed,
                    ),
                    boxShadow: provider.isLoading
                        ? []
                        : [
                            BoxShadow(
                              color: DNFTheme.accentRed.withOpacity(0.3),
                              blurRadius: 6,
                            ),
                          ],
                  ),
                  alignment: Alignment.center,
                  child: provider.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: DNFTheme.textSecondary,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterSelector(GameProvider provider) {
    return SizedBox(
      height: 34,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: provider.party.length,
        itemBuilder: (_, i) {
          final char = provider.party[i];
          final isSelected = provider.selectedIndex == i;
          return GestureDetector(
            onTap: () => provider.selectCharacter(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected
                    ? char.classColor.withOpacity(0.25)
                    : DNFTheme.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isSelected
                      ? char.classColor.withOpacity(0.7)
                      : DNFTheme.borderDark,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: Image.asset(
                      char.avatarPath,
                      width: 18,
                      height: 18,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    char.name.split(' ').first,
                    style: TextStyle(
                      color: isSelected ? char.classColor : DNFTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  if (!char.isAlive) ...[
                    const SizedBox(width: 4),
                    const Text('💀', style: TextStyle(fontSize: 10)),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showXpDialog(BuildContext context, GameProvider provider) {
    final controller = TextEditingController(text: '50');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DNFTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: DNFTheme.borderGold),
        ),
        title: const Text('✨ Assegna XP', style: TextStyle(color: DNFTheme.textGold)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: DNFTheme.textPrimary),
          decoration: InputDecoration(
            hintText: 'Punti esperienza',
            hintStyle: const TextStyle(color: DNFTheme.textMuted),
            filled: true,
            fillColor: DNFTheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: DNFTheme.borderDark),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla', style: TextStyle(color: DNFTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              final xp = int.tryParse(controller.text) ?? 0;
              if (xp > 0) provider.grantExperience(xp);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: DNFTheme.accentGold),
            child: const Text('Assegna', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ---- CHAT BUBBLE ----

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    if (message.isLoading) return _buildLoadingBubble();

    switch (message.type) {
      case MessageType.player:
        return _buildPlayerBubble();
      case MessageType.master:
        return _buildMasterBubble();
      case MessageType.combat:
        return _buildSystemBubble(
          DNFTheme.chatCombat,
          DNFTheme.chatCombatBorder,
        );
      case MessageType.system:
        return _buildSystemBubble(
          DNFTheme.chatSystem,
          DNFTheme.chatSystemBorder,
        );
      case MessageType.levelUp:
        return _buildLevelUpBubble();
    }
  }

  Widget _buildPlayerBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.characterAvatar != null) ...[
            ClipOval(
              child: Image.asset(
                message.characterAvatar!,
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: DNFTheme.chatPlayer,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(10),
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                border: Border.all(color: DNFTheme.chatPlayerBorder, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.characterName != null)
                    Text(
                      message.characterName!,
                      style: const TextStyle(
                        color: DNFTheme.textGold,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  Text(
                    message.content,
                    style: const TextStyle(
                      color: DNFTheme.textHighlight,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMasterBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, right: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: DNFTheme.chatMaster,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: DNFTheme.chatMasterBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 6,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('🎲', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 5),
                const Text(
                  'DUNGEON MASTER',
                  style: TextStyle(
                    color: DNFTheme.accentPurple,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            _buildFormattedText(message.content),
          ],
        ),
      ),
    );
  }

  Widget _buildFormattedText(String text) {
    // Parsing semplice di **grassetto** e *corsivo*
    final spans = <TextSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*|(.+?)(?=\*\*|\*|$)', dotAll: true);
    
    for (final match in regex.allMatches(text)) {
      if (match.group(1) != null) {
        // **grassetto**
        spans.add(TextSpan(
          text: match.group(1),
          style: const TextStyle(
            color: DNFTheme.textHighlight,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ));
      } else if (match.group(2) != null) {
        // *corsivo*
        spans.add(TextSpan(
          text: match.group(2),
          style: const TextStyle(
            color: DNFTheme.textSecondary,
            fontStyle: FontStyle.italic,
            fontSize: 13,
          ),
        ));
      } else if (match.group(3) != null && match.group(3)!.isNotEmpty) {
        spans.add(TextSpan(
          text: match.group(3),
          style: const TextStyle(
            color: DNFTheme.textPrimary,
            fontSize: 13,
            height: 1.5,
          ),
        ));
      }
    }

    return RichText(text: TextSpan(children: spans));
  }

  Widget _buildSystemBubble(Color bg, Color border) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: border, width: 1),
        ),
        child: Text(
          message.content,
          style: const TextStyle(color: DNFTheme.textSecondary, fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildLevelUpBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: DNFTheme.chatLevelUp,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: DNFTheme.chatLevelUpBorder, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: DNFTheme.accentGold.withOpacity(0.2),
              blurRadius: 8,
            ),
          ],
        ),
        child: Text(
          message.content,
          style: const TextStyle(
            color: DNFTheme.textGold,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildLoadingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, right: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: DNFTheme.chatMaster,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: DNFTheme.chatMasterBorder, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎲', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 10),
            _DotLoadingIndicator(),
          ],
        ),
      ),
    );
  }
}

class _DotLoadingIndicator extends StatefulWidget {
  @override
  State<_DotLoadingIndicator> createState() => _DotLoadingIndicatorState();
}

class _DotLoadingIndicatorState extends State<_DotLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Row(
          children: List.generate(3, (i) {
            final delay = i / 3;
            final t = (_controller.value - delay).clamp(0.0, 1.0);
            final opacity = (0.3 + 0.7 * (t < 0.5 ? t * 2 : (1 - t) * 2)).clamp(0.0, 1.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: DNFTheme.accentPurple.withOpacity(opacity),
              ),
            );
          }),
        );
      },
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _HeaderButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: DNFTheme.surface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: DNFTheme.borderDark),
        ),
        child: Text(
          label,
          style: const TextStyle(color: DNFTheme.textSecondary, fontSize: 11),
        ),
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _StartButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: DNFTheme.buttonRed,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: DNFTheme.accentRed, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: DNFTheme.accentRed.withOpacity(0.3),
              blurRadius: 10,
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}