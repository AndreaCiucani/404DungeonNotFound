import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/character.dart';
import '../models/chat_message.dart';
import '../providers/game_provider.dart';
import '../services/llm_service.dart';
import '../theme/dnf_theme.dart';

class ChatPanel extends StatefulWidget {
  const ChatPanel({super.key});

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final LLMService _llmService = LLMService();

  // Stato del selettore espandibile
  bool _speakerMenuOpen = false;
  late AnimationController _menuAnimController;
  late Animation<double> _menuFadeAnim;
  late Animation<double> _menuSlideAnim;

  @override
  void initState() {
    super.initState();
    _menuAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _menuFadeAnim = CurvedAnimation(
      parent: _menuAnimController,
      curve: Curves.easeOut,
    );
    _menuSlideAnim = Tween<double>(begin: -8, end: 0).animate(
      CurvedAnimation(parent: _menuAnimController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _menuAnimController.dispose();
    super.dispose();
  }

  void _toggleSpeakerMenu() {
    setState(() => _speakerMenuOpen = !_speakerMenuOpen);
    if (_speakerMenuOpen) {
      _menuAnimController.forward();
    } else {
      _menuAnimController.reverse();
    }
  }

  void _closeSpeakerMenu() {
    if (_speakerMenuOpen) {
      setState(() => _speakerMenuOpen = false);
      _menuAnimController.reverse();
    }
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
    // Usa activeSpeaker — completamente indipendente dalla scheda destra
    final speaker = provider.activeSpeaker;

    _controller.clear();
    _closeSpeakerMenu();
    provider.addPlayerMessage(text, speaker.id);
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
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients &&
              _scrollController.position.pixels >
                  _scrollController.position.maxScrollExtent - 200) {
            _scrollToBottom();
          }
        });

        return GestureDetector(
          // Chiudi il menu se si tocca fuori
          onTap: _closeSpeakerMenu,
          child: Container(
            decoration: DNFTheme.panelDecoration,
            child: Column(
              children: [
                _buildHeader(provider),
                const Divider(color: DNFTheme.borderDark, height: 1),
                Expanded(
                  child: provider.messages.isEmpty
                      ? _buildWelcomeScreen(provider)
                      : _buildMessageList(provider),
                ),
                const Divider(color: DNFTheme.borderDark, height: 1),
                _buildInputArea(provider),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────── HEADER ───────────────────────────

  Widget _buildHeader(GameProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Text('🎲', style: TextStyle(fontSize: 16)),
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
          _HeaderButton(label: '✨ XP', onTap: () => _showXpDialog(context, provider)),
          const SizedBox(width: 6),
          _HeaderButton(
            label: '🔄 Nuova',
            onTap: () => _showNewSessionDialog(context, provider),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── WELCOME ───────────────────────────

  Widget _buildWelcomeScreen(GameProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚔️', style: TextStyle(fontSize: 52)),
            const SizedBox(height: 16),
            const Text(
              '404 Dungeon Not Found',
              style: TextStyle(
                color: DNFTheme.textGold,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Il Dungeon Master attende la vostra prima mossa...',
              style: TextStyle(color: DNFTheme.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            _StartButton(
              label: '🎲 Inizia l\'Avventura',
              onTap: () async {
                provider.setLoading(true);
                final response = await _llmService.sendMessage(
                  'Benvenuti! Inizia una nuova campagna di D&D 5e in italiano. '
                  'Presenta il setting iniziale con atmosfera epica, descrivi '
                  'l\'ambientazione e dai al party la loro prima missione o sfida. '
                  'Sii coinvolgente e usa descrizioni sensoriali ricche.',
                );
                provider.addMasterMessage(response);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────── MESSAGGI ───────────────────────────

  Widget _buildMessageList(GameProvider provider) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount: provider.messages.length,
      itemBuilder: (_, i) => _ChatBubble(message: provider.messages[i]),
    );
  }

  // ─────────────────────────── INPUT AREA ───────────────────────────

  Widget _buildInputArea(GameProvider provider) {
    final speaker = provider.activeSpeaker;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Selettore parlante espandibile
          _buildSpeakerSelector(provider),
          const SizedBox(height: 8),
          // Riga input + invio
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Indicatore personaggio attivo + campo testo
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: DNFTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _speakerMenuOpen
                          ? speaker.classColor.withOpacity(0.6)
                          : DNFTheme.borderDark,
                      width: _speakerMenuOpen ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar del parlante cliccabile
                      GestureDetector(
                        onTap: _toggleSpeakerMenu,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                          child: Stack(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: speaker.classColor,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: speaker.classColor.withOpacity(0.4),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    speaker.avatarPath,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              // Freccia che indica che è espandibile
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: AnimatedRotation(
                                  turns: _speakerMenuOpen ? 0.5 : 0,
                                  duration: const Duration(milliseconds: 280),
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: speaker.classColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.keyboard_arrow_up,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Campo testo
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          enabled: !provider.isLoading,
                          style: const TextStyle(
                            color: DNFTheme.textPrimary,
                            fontSize: 13,
                          ),
                          maxLines: null,
                          onSubmitted: (_) {
                            if (!provider.isLoading) _sendMessage();
                          },
                          decoration: InputDecoration(
                            hintText:
                                'Cosa fa ${speaker.name.split(" ").first}?',
                            hintStyle: TextStyle(
                              color: speaker.classColor.withOpacity(0.4),
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Bottone invia
              _SendButton(
                isLoading: provider.isLoading,
                onTap: provider.isLoading ? null : _sendMessage,
                color: provider.activeSpeaker.classColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────── SELETTORE ESPANDIBILE ───────────────────────

  Widget _buildSpeakerSelector(GameProvider provider) {
    return AnimatedBuilder(
      animation: _menuAnimController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _menuFadeAnim,
          child: Transform.translate(
            offset: Offset(0, _menuSlideAnim.value),
            child: _speakerMenuOpen
                ? _buildExpandedSpeakerMenu(provider)
                : const SizedBox.shrink(),
          ),
        );
      },
    );
  }

  Widget _buildExpandedSpeakerMenu(GameProvider provider) {
    return GestureDetector(
      onTap: () {}, // Blocca propagazione al GestureDetector padre
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: DNFTheme.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: DNFTheme.borderGold, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Label
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 2),
              child: Row(
                children: [
                  const Text(
                    '🗣️  Chi parla?',
                    style: TextStyle(
                      color: DNFTheme.textGold,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _closeSpeakerMenu,
                    child: const Icon(
                      Icons.close,
                      color: DNFTheme.textMuted,
                      size: 14,
                    ),
                  ),
                ],
              ),
            ),
            // Cards dei personaggi
            Row(
              children: List.generate(provider.party.length, (i) {
                final char = provider.party[i];
                final isActive = provider.activeSpeakerIndex == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      provider.selectSpeaker(i);
                      _closeSpeakerMenu();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 6),
                      decoration: BoxDecoration(
                        color: isActive
                            ? char.classColor.withOpacity(0.2)
                            : DNFTheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isActive
                              ? char.classColor
                              : DNFTheme.borderDark,
                          width: isActive ? 1.5 : 1,
                        ),
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: char.classColor.withOpacity(0.25),
                                  blurRadius: 8,
                                )
                              ]
                            : [],
                      ),
                      child: Column(
                        children: [
                          // Avatar
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              if (isActive)
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: char.classColor.withOpacity(0.15),
                                  ),
                                ),
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isActive
                                        ? char.classColor
                                        : DNFTheme.borderDark,
                                    width: isActive ? 2 : 1,
                                  ),
                                ),
                                child: ClipOval(
                                  child: Stack(
                                    children: [
                                      Image.asset(
                                        char.avatarPath,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: double.infinity,
                                      ),
                                      if (!char.isAlive)
                                        Container(
                                          color: Colors.black.withOpacity(0.65),
                                          alignment: Alignment.center,
                                          child: const Text('💀',
                                              style: TextStyle(fontSize: 16)),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              // Badge "parlante"
                              if (isActive)
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: char.classColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: DNFTheme.cardBg, width: 1.5),
                                    ),
                                    child: const Icon(Icons.mic,
                                        color: Colors.white, size: 9),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          // Nome (solo primo)
                          Text(
                            char.name.split(' ').first,
                            style: TextStyle(
                              color: isActive
                                  ? char.classColor
                                  : DNFTheme.textSecondary,
                              fontSize: 10,
                              fontWeight: isActive
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          // Classe
                          Text(
                            char.classString,
                            style: TextStyle(
                              color: isActive
                                  ? char.classColor.withOpacity(0.7)
                                  : DNFTheme.textMuted,
                              fontSize: 8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Mini HP bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: char.hpPercent.clamp(0.0, 1.0),
                              backgroundColor: DNFTheme.surface,
                              valueColor: AlwaysStoppedAnimation(char.hpColor),
                              minHeight: 3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────── DIALOGS ───────────────────────────

  void _showNewSessionDialog(BuildContext context, GameProvider provider) {
    _llmService.clearHistory();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DNFTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: DNFTheme.borderGold),
        ),
        title: const Text('Nuova Sessione',
            style: TextStyle(color: DNFTheme.textGold)),
        content: const Text(
          'Vuoi iniziare una nuova avventura? La storia attuale andrà persa.',
          style: TextStyle(color: DNFTheme.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla',
                style: TextStyle(color: DNFTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              provider.addMasterMessage(
                '📖 *Una nuova avventura ha inizio...*\n\nIl vento porta con sé l\'odore di avventura e pericolo. Il vostro party si ritrova all\'ingresso di una nuova sfida. Cosa farete?',
              );
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: DNFTheme.accentRed),
            child: const Text('Nuova Avventura',
                style: TextStyle(color: Colors.white)),
          ),
        ],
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
        title: const Text('✨ Assegna XP',
            style: TextStyle(color: DNFTheme.textGold)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: DNFTheme.textPrimary),
          decoration: InputDecoration(
            hintText: 'Punti esperienza per tutto il party',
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
            child: const Text('Annulla',
                style: TextStyle(color: DNFTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              final xp = int.tryParse(controller.text) ?? 0;
              if (xp > 0) provider.grantExperience(xp);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: DNFTheme.accentGold),
            child: const Text('Assegna',
                style: TextStyle(
                    color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
//  CHAT BUBBLE
// ══════════════════════════════════════════════════════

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
            DNFTheme.chatCombat, DNFTheme.chatCombatBorder);
      case MessageType.system:
        return _buildSystemBubble(
            DNFTheme.chatSystem, DNFTheme.chatSystemBorder);
      case MessageType.levelUp:
        return _buildLevelUpBubble();
    }
  }

  Widget _buildPlayerBubble() {
    final charColor = message.characterColor ?? DNFTheme.textGold;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar con glow del colore classe
          if (message.characterAvatar != null) ...[
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: charColor.withOpacity(0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  message.characterAvatar!,
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header nome + classe
                if (message.characterName != null)
                  Row(
                    children: [
                      Text(
                        message.characterName!.split(' ').first,
                        style: TextStyle(
                          color: charColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (message.characterClass != null) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: charColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(
                                color: charColor.withOpacity(0.3)),
                          ),
                          child: Text(
                            message.characterClass!,
                            style: TextStyle(
                              color: charColor.withOpacity(0.8),
                              fontSize: 8,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                const SizedBox(height: 3),
                // Bolla messaggio
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: DNFTheme.chatPlayer,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(10),
                      bottomLeft: Radius.circular(10),
                      bottomRight: Radius.circular(10),
                    ),
                    border: Border.all(
                      color: charColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    message.content,
                    style: const TextStyle(
                      color: DNFTheme.textHighlight,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMasterBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: DNFTheme.chatMaster,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: DNFTheme.chatMasterBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: DNFTheme.accentPurple.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: DNFTheme.accentPurple.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                        color: DNFTheme.accentPurple.withOpacity(0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🎲', style: TextStyle(fontSize: 10)),
                      SizedBox(width: 4),
                      Text(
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
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildFormattedText(message.content),
          ],
        ),
      ),
    );
  }

  Widget _buildFormattedText(String text) {
    final spans = <TextSpan>[];
    final regex =
        RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*|(.+?)(?=\*\*|\*|$)', dotAll: true);
    for (final match in regex.allMatches(text)) {
      if (match.group(1) != null) {
        spans.add(TextSpan(
          text: match.group(1),
          style: const TextStyle(
            color: DNFTheme.textHighlight,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ));
      } else if (match.group(2) != null) {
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
            height: 1.55,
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: DNFTheme.chatLevelUp,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: DNFTheme.chatLevelUpBorder, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: DNFTheme.accentGold.withOpacity(0.25),
              blurRadius: 12,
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
      padding: const EdgeInsets.only(bottom: 12, right: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: DNFTheme.chatMaster,
          borderRadius: BorderRadius.circular(10),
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

// ══════════════════════════════════════════════════════
//  SEND BUTTON ANIMATO
// ══════════════════════════════════════════════════════

class _SendButton extends StatefulWidget {
  final bool isLoading;
  final VoidCallback? onTap;
  final Color color;

  const _SendButton({
    required this.isLoading,
    required this.onTap,
    required this.color,
  });

  @override
  State<_SendButton> createState() => _SendButtonState();
}

class _SendButtonState extends State<_SendButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: widget.isLoading
              ? DNFTheme.borderDark
              : (_pressed
                  ? widget.color.withOpacity(0.6)
                  : widget.color.withOpacity(0.85)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: widget.isLoading ? DNFTheme.borderDark : widget.color,
            width: 1.5,
          ),
          boxShadow: widget.isLoading || _pressed
              ? []
              : [
                  BoxShadow(
                    color: widget.color.withOpacity(0.35),
                    blurRadius: 8,
                    spreadRadius: 0,
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: widget.isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: DNFTheme.textSecondary,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
//  DOT LOADING
// ══════════════════════════════════════════════════════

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
            final opacity =
                (0.3 + 0.7 * (t < 0.5 ? t * 2 : (1 - t) * 2)).clamp(0.0, 1.0);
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

// ══════════════════════════════════════════════════════
//  WIDGETS MINORI
// ══════════════════════════════════════════════════════

class _HeaderButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _HeaderButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: DNFTheme.surface,
          borderRadius: BorderRadius.circular(6),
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
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
        decoration: BoxDecoration(
          color: DNFTheme.buttonRed,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: DNFTheme.accentRed, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: DNFTheme.accentRed.withOpacity(0.35),
              blurRadius: 14,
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
