import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/character.dart';
import '../providers/game_provider.dart';
import '../theme/dnf_theme.dart';

class SkillsView extends StatelessWidget {
  const SkillsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, provider, _) {
        final char = provider.selectedCharacter;
        final abilities = _getAbilitiesForClass(char.characterClass);

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: abilities.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (_, i) {
            final ability = abilities[i];
            final canUse = char.currentMana >= ability['manaCost'];
            return _AbilityTile(
              ability: ability,
              canUse: canUse,
              onUse: canUse
                  ? () {
                      if (ability['manaCost'] > 0) {
                        char.useMana(ability['manaCost']);
                        provider.selectCharacter(provider.selectedIndex); // force rebuild
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${char.name} usa ${ability['name']}!'),
                          backgroundColor: DNFTheme.accentPurple,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  : null,
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> _getAbilitiesForClass(CharacterClass cls) {
    switch (cls) {
      case CharacterClass.warrior:
        return [
          {'name': 'Attacco Poderoso', 'icon': '⚔️', 'desc': 'Attacco con +2 al danno', 'manaCost': 0, 'type': 'Attivo'},
          {'name': 'Seconda Offensiva', 'icon': '🗡️', 'desc': 'Attacca due volte in un turno', 'manaCost': 0, 'type': 'Azione Bonus'},
          {'name': 'Grido di Battaglia', 'icon': '📯', 'desc': '+2 ai TPC per tutti gli alleati', 'manaCost': 5, 'type': 'Attivo'},
          {'name': 'Furia', 'icon': '😤', 'desc': 'Vantaggio agli attacchi per 1 min', 'manaCost': 8, 'type': 'Attivo'},
          {'name': 'Forza Bruta', 'icon': '💪', 'desc': 'Sfonda le difese nemiche', 'manaCost': 6, 'type': 'Passivo'},
        ];
      case CharacterClass.mage:
        return [
          {'name': 'Dardo Incantato', 'icon': '✨', 'desc': '3 dardi magici da 1d4+1', 'manaCost': 4, 'type': '1° Livello'},
          {'name': 'Mano Bruciante', 'icon': '🔥', 'desc': 'Cono di fuoco 3d6 danni', 'manaCost': 8, 'type': '1° Livello'},
          {'name': 'Palla di Fuoco', 'icon': '🎱', 'desc': 'Esplosione 8d6 danni, raggio 6m', 'manaCost': 18, 'type': '3° Livello'},
          {'name': 'Scudo Arcano', 'icon': '🔵', 'desc': '+5 alla CA fino al prossimo turno', 'manaCost': 6, 'type': '1° Livello'},
          {'name': 'Dardo del Ghiaccio', 'icon': '❄️', 'desc': '3d6 danni da freddo + rallenta', 'manaCost': 10, 'type': '2° Livello'},
        ];
      case CharacterClass.rogue:
        return [
          {'name': 'Attacco Furtivo', 'icon': '🗡️', 'desc': '+2d6 danni se vantaggio', 'manaCost': 0, 'type': 'Passivo'},
          {'name': 'Disengage', 'icon': '💨', 'desc': 'Allontanati senza provocare AoO', 'manaCost': 0, 'type': 'Azione'},
          {'name': 'Borseggio', 'icon': '🤏', 'desc': 'Ruba un oggetto senza essere visto', 'manaCost': 0, 'type': 'Abilità'},
          {'name': 'Veleno da Contatto', 'icon': '☠️', 'desc': 'Applica veleno su un\'arma', 'manaCost': 4, 'type': 'Attivo'},
          {'name': 'Mimetismo', 'icon': '👤', 'desc': 'Diventa invisibile in ombra', 'manaCost': 8, 'type': 'Attivo'},
        ];
      case CharacterClass.cleric:
        return [
          {'name': 'Cura Ferite', 'icon': '💚', 'desc': 'Cura 1d8+MOD HP a un alleato', 'manaCost': 6, 'type': '1° Livello'},
          {'name': 'Luce Sacra', 'icon': '☀️', 'desc': '2d8 danni sacri ai non-morti', 'manaCost': 8, 'type': '1° Livello'},
          {'name': 'Benedizione', 'icon': '🙏', 'desc': '+1d4 agli attacchi per 1 min', 'manaCost': 10, 'type': '1° Livello'},
          {'name': 'Scaccia Non-Morti', 'icon': '✝️', 'desc': 'Mette in fuga i non-morti vicini', 'manaCost': 12, 'type': 'Divino'},
          {'name': 'Parola di Guarigione', 'icon': '📿', 'desc': 'Cura 1d4+MOD HP come azione bonus', 'manaCost': 4, 'type': '1° Livello'},
        ];
      case CharacterClass.ranger:
        return [
          {'name': 'Pioggia di Frecce', 'icon': '🏹', 'desc': 'Scaglia 3 frecce su bersagli diversi', 'manaCost': 0, 'type': 'Attivo'},
          {'name': 'Tiro Preciso', 'icon': '🎯', 'desc': 'Ignora la copertura parziale, +2 TPC', 'manaCost': 0, 'type': 'Passivo'},
          {'name': 'Nemico Prescelto', 'icon': '👁️', 'desc': '+2d6 danni al tipo di nemico scelto', 'manaCost': 0, 'type': 'Passivo'},
          {'name': 'Freccia Incantata', 'icon': '✨', 'desc': 'Freccia magica +1d6 danno da forza', 'manaCost': 5, 'type': 'Incantesimo'},
          {'name': 'Passo del Bosco', 'icon': '🌿', 'desc': 'Muoviti nel terreno difficile senza penalità', 'manaCost': 0, 'type': 'Passivo'},
          {'name': 'Legame Bestiale', 'icon': '🦅', 'desc': 'Il tuo compagno animale attacca con te', 'manaCost': 8, 'type': 'Attivo'},
        ];
      case CharacterClass.warlock:
        return [
          {'name': 'Raggio dell\'Oscurità', 'icon': '🖤', 'desc': '2d10 danni da forza, nessun TPS', 'manaCost': 6, 'type': 'Invocazione'},
          {'name': 'Fame del Vuoto', 'icon': '🌀', 'desc': 'Assorbi 1d8 HP dal nemico colpito', 'manaCost': 8, 'type': 'Oscura'},
          {'name': 'Anatema', 'icon': '💀', 'desc': 'Maledici un nemico: -1d4 a tutti i tiri', 'manaCost': 10, 'type': 'Maledizione'},
          {'name': 'Velo delle Ombre', 'icon': '🌑', 'desc': 'Diventa invisibile nelle aree buie', 'manaCost': 7, 'type': 'Oscura'},
          {'name': 'Patto del Sangue', 'icon': '🩸', 'desc': 'Sacrifica 5 HP per +10 al prossimo attacco', 'manaCost': 0, 'type': 'Patto'},
          {'name': 'Richiamo delle Ombre', 'icon': '👥', 'desc': 'Evoca 2 ombre servitori per 1 minuto', 'manaCost': 18, 'type': 'Evocazione'},
        ];
    }
  }
}

class _AbilityTile extends StatelessWidget {
  final Map<String, dynamic> ability;
  final bool canUse;
  final VoidCallback? onUse;

  const _AbilityTile({
    required this.ability,
    required this.canUse,
    this.onUse,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: DNFTheme.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: canUse ? DNFTheme.borderDark : DNFTheme.borderDark.withOpacity(0.4),
        ),
      ),
      child: Row(
        children: [
          Text(ability['icon'], style: TextStyle(
            fontSize: 20,
            color: canUse ? Colors.white : Colors.white38,
          )),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      ability['name'],
                      style: TextStyle(
                        color: canUse ? DNFTheme.textPrimary : DNFTheme.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: DNFTheme.accentPurple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: DNFTheme.accentPurple.withOpacity(0.4)),
                      ),
                      child: Text(
                        ability['type'],
                        style: const TextStyle(color: DNFTheme.accentPurple, fontSize: 8),
                      ),
                    ),
                  ],
                ),
                Text(
                  ability['desc'],
                  style: const TextStyle(color: DNFTheme.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
          Column(
            children: [
              if (ability['manaCost'] > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('💙', style: TextStyle(fontSize: 10)),
                    Text(
                      '${ability['manaCost']}',
                      style: const TextStyle(color: DNFTheme.manaColor, fontSize: 11),
                    ),
                  ],
                ),
              const SizedBox(height: 3),
              if (onUse != null)
                GestureDetector(
                  onTap: onUse,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: DNFTheme.accentPurple.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: DNFTheme.accentPurple.withOpacity(0.5)),
                    ),
                    child: const Text(
                      'Usa',
                      style: TextStyle(color: DNFTheme.accentPurple, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              else if (ability['manaCost'] > 0)
                const Text('N/A', style: TextStyle(color: DNFTheme.textMuted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}