import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/character.dart';
import '../../providers/game_provider.dart';
import '../../theme/dnf_theme.dart';
import '../../widgets/stat_bar.dart';
import '../../widgets/stats_view.dart';
import '../../widgets/inventory_view.dart';
import '../../widgets/skills_view.dart';

class CharacterPanel extends StatefulWidget {
  const CharacterPanel({super.key});

  @override
  State<CharacterPanel> createState() => _CharacterPanelState();
}

class _CharacterPanelState extends State<CharacterPanel> {
  final PageController _pageController = PageController();
  int _activeTab = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    setState(() => _activeTab = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, provider, _) {
        final char = provider.selectedCharacter;
        return Container(
          decoration: DNFTheme.panelDecoration,
          child: Column(
            children: [
              // Party icons
              _buildPartyRow(provider),
              const Divider(color: DNFTheme.borderDark, height: 1),

              // Character header con immagine
              _buildCharacterHeader(char),

              const Divider(color: DNFTheme.borderDark, height: 1),

              // Tab navigation
              _buildTabBar(),

              // Content
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _activeTab = i),
                  children: const [
                    Padding(padding: EdgeInsets.all(10), child: StatsView()),
                    Padding(padding: EdgeInsets.all(10), child: InventoryView()),
                    Padding(padding: EdgeInsets.all(10), child: SkillsView()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPartyRow(GameProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(provider.party.length, (i) {
          final char = provider.party[i];
          final isSelected = provider.selectedIndex == i;
          return GestureDetector(
            onTap: () => provider.selectCharacter(i),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: isSelected ? 52 : 36,
                  height: isSelected ? 52 : 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? char.classColor : DNFTheme.borderDark,
                      width: isSelected ? 2.5 : 1.5,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: char.classColor.withOpacity(0.4),
                              blurRadius: 8,
                            )
                          ]
                        : [],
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
                            color: Colors.black.withOpacity(0.6),
                            alignment: Alignment.center,
                            child: const Text('💀', style: TextStyle(fontSize: 14)),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                // Mini HP bar
                SizedBox(
                  width: isSelected ? 52 : 36,
                  child: StatBar(
                    current: char.currentHp,
                    max: char.maxHp,
                    color: char.hpColor,
                    height: 3,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCharacterHeader(Character char) {
    return Column(
      children: [
        // Nome e classe
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      char.name,
                      style: const TextStyle(
                        color: DNFTheme.textGold,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: char.classColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: char.classColor.withOpacity(0.4)),
                          ),
                          child: Text(
                            char.classString,
                            style: TextStyle(color: char.classColor, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Liv. ${char.level}',
                          style: const TextStyle(color: DNFTheme.textSecondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!char.isAlive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: DNFTheme.accentRed.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: DNFTheme.accentRed.withOpacity(0.5)),
                  ),
                  child: const Text(
                    '💀 CADUTO',
                    style: TextStyle(color: DNFTheme.accentRed, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
        ),
        // Immagine personaggio
        Container(
          height: 200,
          margin: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: char.classColor.withOpacity(0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: char.classColor.withOpacity(0.15),
                blurRadius: 10,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  char.imagePath,
                  fit: BoxFit.cover,
                ),
                // Overlay HP/Mana mini sopra l'immagine
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '❤️ ${char.currentHp}/${char.maxHp}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              StatBar(
                                current: char.currentHp,
                                max: char.maxHp,
                                color: char.hpColor,
                                height: 5,
                              ),
                              if (char.maxMana > 0) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '💙 ${char.currentMana}/${char.maxMana}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                StatBar(
                                  current: char.currentMana,
                                  max: char.maxMana,
                                  color: DNFTheme.manaColor,
                                  height: 5,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    final tabs = ['Statistiche', 'Zaino', 'Abilità'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isActive = _activeTab == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => _switchTab(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? DNFTheme.accentGold.withOpacity(0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isActive ? DNFTheme.accentGold.withOpacity(0.4) : Colors.transparent,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  tabs[i],
                  style: TextStyle(
                    color: isActive ? DNFTheme.textGold : DNFTheme.textMuted,
                    fontSize: 11,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}