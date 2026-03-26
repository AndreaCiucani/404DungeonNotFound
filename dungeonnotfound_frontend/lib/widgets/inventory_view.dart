import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/character.dart';
import '../../providers/game_provider.dart';
import '../../theme/dnf_theme.dart';

class InventoryView extends StatelessWidget {
  const InventoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, provider, _) {
        final char = provider.selectedCharacter;
        final inventory = char.inventory;

        if (inventory.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('🎒', style: TextStyle(fontSize: 36)),
                SizedBox(height: 8),
                Text(
                  'Zaino vuoto',
                  style: TextStyle(color: DNFTheme.textMuted, fontSize: 13),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: inventory.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (_, i) {
            final item = inventory[i];
            return _ItemTile(
              item: item,
              onUse: item.type == ItemType.potion || item.type == ItemType.scroll
                  ? () => provider.useItem(char.id, item)
                  : null,
            );
          },
        );
      },
    );
  }
}

class _ItemTile extends StatelessWidget {
  final InventoryItem item;
  final VoidCallback? onUse;

  const _ItemTile({required this.item, this.onUse});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: DNFTheme.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: DNFTheme.borderDark, width: 1),
      ),
      child: Row(
        children: [
          Text(item.icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        color: DNFTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (item.quantity > 1) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: DNFTheme.borderDark,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          'x${item.quantity}',
                          style: const TextStyle(
                            color: DNFTheme.textGold,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  item.description,
                  style: const TextStyle(color: DNFTheme.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
          if (onUse != null)
            GestureDetector(
              onTap: onUse,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: DNFTheme.accentGreen.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: DNFTheme.accentGreen.withOpacity(0.5)),
                ),
                child: const Text(
                  'Usa',
                  style: TextStyle(
                    color: DNFTheme.accentGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}