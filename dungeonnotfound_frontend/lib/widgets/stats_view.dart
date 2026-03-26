import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/character.dart';
import '../../providers/game_provider.dart';
import '../../theme/dnf_theme.dart';
import '../../widgets/stat_bar.dart';

class StatsView extends StatelessWidget {
  const StatsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, provider, _) {
        final char = provider.selectedCharacter;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barre HP e Mana
              CharacterVitalBars(
                currentHp: char.currentHp,
                maxHp: char.maxHp,
                currentMana: char.currentMana,
                maxMana: char.maxMana,
                level: char.level,
                classString: char.classString,
                hpColor: char.hpColor,
              ),
              const SizedBox(height: 12),

              // XP Bar
              _buildXpBar(char),
              const SizedBox(height: 12),

              // Bottoni azioni rapide
              _buildQuickActions(context, char, provider),
              const SizedBox(height: 12),

              // Stats D&D in griglia
              _buildStatsGrid(char),
              const SizedBox(height: 10),

              // Info combattimento
              _buildCombatInfo(char),
              const SizedBox(height: 8),

              // Status Effect
              if (char.statusEffect != StatusEffect.none)
                _buildStatusBadge(char.statusEffect),
            ],
          ),
        );
      },
    );
  }

  Widget _buildXpBar(Character char) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('EXP', style: TextStyle(
              color: DNFTheme.textGold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            )),
            const SizedBox(width: 6),
            Text(
              '${char.experience}/${char.experienceToNextLevel}',
              style: const TextStyle(
                color: DNFTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        StatBar(
          current: char.experience,
          max: char.experienceToNextLevel,
          color: DNFTheme.xpColor,
          height: 6,
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context, Character char, GameProvider provider) {
    return Row(
      children: [
        // Danno
        Expanded(
          child: _ActionButton(
            label: '⚔️ Danno',
            color: DNFTheme.accentRed,
            onTap: () => _showDamageDialog(context, char, provider),
          ),
        ),
        const SizedBox(width: 6),
        // Cura
        Expanded(
          child: _ActionButton(
            label: '💚 Cura',
            color: DNFTheme.accentGreen,
            onTap: () => _showHealDialog(context, char, provider),
          ),
        ),
        const SizedBox(width: 6),
        // Riposo breve
        Expanded(
          child: _ActionButton(
            label: '🌙 Riposo',
            color: DNFTheme.accentBlue,
            onTap: () => _showRestDialog(context, provider),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(Character char) {
    final stats = [
      _StatEntry('FORZA', char.strength, char.strModifier),
      _StatEntry('DESTREZZA', char.dexterity, char.dexModifier),
      _StatEntry('COSTITUZIONE', char.constitution, char.conModifier),
      _StatEntry('INTELLIGENZA', char.intelligence, char.intModifier),
      _StatEntry('SAGGEZZA', char.wisdom, char.wisModifier),
      _StatEntry('CARISMA', char.charisma, char.chaModifier),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.8,
      crossAxisSpacing: 6,
      mainAxisSpacing: 6,
      children: stats.map((s) => _buildStatTile(s)).toList(),
    );
  }

  Widget _buildStatTile(_StatEntry stat) {
    final modString = stat.modifier >= 0 ? '+${stat.modifier}' : '${stat.modifier}';
    return Container(
      decoration: DNFTheme.statBoxDecoration,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  stat.name,
                  style: const TextStyle(
                    color: DNFTheme.textMuted,
                    fontSize: 8,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  '${stat.value}',
                  style: const TextStyle(
                    color: DNFTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: DNFTheme.borderDark,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              modString,
              style: TextStyle(
                color: stat.modifier >= 0 ? DNFTheme.accentGreen : DNFTheme.accentRed,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCombatInfo(Character char) {
    return Row(
      children: [
        _buildInfoChip('🛡️ CA', '${char.armorClass}'),
        const SizedBox(width: 6),
        _buildInfoChip('⚡ Iniziativa', char.initiative >= 0 ? '+${char.initiative}' : '${char.initiative}'),
        const SizedBox(width: 6),
        _buildInfoChip('👟 Velocità', '${char.speed}ft'),
      ],
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: DNFTheme.statBoxDecoration,
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: DNFTheme.textMuted, fontSize: 9)),
            Text(value, style: const TextStyle(
              color: DNFTheme.textGold,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(StatusEffect effect) {
    final info = _getStatusInfo(effect);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: info['color'].withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: info['color'], width: 1),
      ),
      child: Row(
        children: [
          Text(info['icon'], style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Text(
            'Status: ${info['label']}',
            style: TextStyle(color: info['color'], fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getStatusInfo(StatusEffect effect) {
    switch (effect) {
      case StatusEffect.poisoned:
        return {'icon': '☠️', 'label': 'Avvelenato', 'color': const Color(0xFF4CAF50)};
      case StatusEffect.burning:
        return {'icon': '🔥', 'label': 'In Fiamme', 'color': const Color(0xFFFF5722)};
      case StatusEffect.frozen:
        return {'icon': '❄️', 'label': 'Congelato', 'color': const Color(0xFF64B5F6)};
      case StatusEffect.blessed:
        return {'icon': '✨', 'label': 'Benedetto', 'color': const Color(0xFFFFD700)};
      case StatusEffect.cursed:
        return {'icon': '💀', 'label': 'Maledetto', 'color': const Color(0xFF9C27B0)};
      default:
        return {'icon': '•', 'label': 'Normale', 'color': DNFTheme.textSecondary};
    }
  }

  // Dialog danni
  void _showDamageDialog(BuildContext context, Character char, GameProvider provider) {
    _showNumberDialog(
      context: context,
      title: '⚔️ Infliggi Danno a ${char.name}',
      confirmLabel: 'Applica Danno',
      confirmColor: DNFTheme.accentRed,
      onConfirm: (amount, source) {
        provider.dealDamage(char.id, amount, source: source);
      },
    );
  }

  // Dialog cura
  void _showHealDialog(BuildContext context, Character char, GameProvider provider) {
    _showNumberDialog(
      context: context,
      title: '💚 Cura ${char.name}',
      confirmLabel: 'Applica Cura',
      confirmColor: DNFTheme.accentGreen,
      onConfirm: (amount, source) {
        provider.healCharacter(char.id, amount, source: source);
      },
    );
  }

  void _showNumberDialog({
    required BuildContext context,
    required String title,
    required String confirmLabel,
    required Color confirmColor,
    required Function(int amount, String source) onConfirm,
  }) {
    final amountController = TextEditingController(text: '1');
    final sourceController = TextEditingController();
    int selectedAmount = 1;
    
    final presets = [1, 4, 6, 8, 10, 12, 20];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: DNFTheme.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: DNFTheme.borderGold, width: 1.5),
            ),
            title: Text(
              title,
              style: const TextStyle(color: DNFTheme.textGold, fontSize: 15),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Preset rapidi
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: presets.map((p) => GestureDetector(
                    onTap: () {
                      setDialogState(() {
                        selectedAmount = p;
                        amountController.text = p.toString();
                      });
                    },
                    child: Container(
                      width: 40,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selectedAmount == p ? confirmColor.withOpacity(0.3) : DNFTheme.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: selectedAmount == p ? confirmColor : DNFTheme.borderDark,
                        ),
                      ),
                      child: Text(
                        'D$p',
                        style: TextStyle(
                          color: selectedAmount == p ? Colors.white : DNFTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 12),
                // Input manuale
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: DNFTheme.textPrimary),
                  onChanged: (v) {
                    final n = int.tryParse(v);
                    if (n != null) setDialogState(() => selectedAmount = n);
                  },
                  decoration: _inputDecoration('Quantità (numero)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: sourceController,
                  style: const TextStyle(color: DNFTheme.textPrimary),
                  decoration: _inputDecoration('Fonte (es: Goblin, Trappola...)'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annulla', style: TextStyle(color: DNFTheme.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () {
                  final amount = int.tryParse(amountController.text) ?? selectedAmount;
                  final source = sourceController.text.isEmpty ? 'nemico' : sourceController.text;
                  onConfirm(amount, source);
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(backgroundColor: confirmColor),
                child: Text(confirmLabel, style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showRestDialog(BuildContext context, GameProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DNFTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: DNFTheme.borderGold, width: 1.5),
        ),
        title: const Text('🌙 Riposo', style: TextStyle(color: DNFTheme.textGold)),
        content: const Text(
          'Che tipo di riposo vuoi fare?',
          style: TextStyle(color: DNFTheme.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla', style: TextStyle(color: DNFTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              provider.shortRest();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: DNFTheme.accentBlue),
            child: const Text('Breve (1h)', style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
          ElevatedButton(
            onPressed: () {
              provider.longRest();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: DNFTheme.accentGreen),
            child: const Text('Lungo (8h)', style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: DNFTheme.textMuted),
      filled: true,
      fillColor: DNFTheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: DNFTheme.borderDark),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: DNFTheme.borderDark),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: DNFTheme.borderGold),
      ),
    );
  }
}

class _StatEntry {
  final String name;
  final int value;
  final int modifier;
  _StatEntry(this.name, this.value, this.modifier);
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.6), width: 1),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: color.withOpacity(0.9),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}