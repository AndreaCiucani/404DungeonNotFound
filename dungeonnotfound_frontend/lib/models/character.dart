import 'package:flutter/material.dart';

enum CharacterClass { warrior, mage, rogue, cleric, ranger, warlock }

enum StatusEffect { none, poisoned, burning, frozen, blessed, cursed }

class Character {
  final String id;
  String name;
  CharacterClass characterClass;
  String imagePath;
  String avatarPath;

  // Stats base D&D
  int strength;
  int dexterity;
  int constitution;
  int intelligence;
  int wisdom;
  int charisma;

  // HP e Mana
  int maxHp;
  int currentHp;
  int maxMana;
  int currentMana;

  // Level e XP
  int level;
  int experience;
  int experienceToNextLevel;

  // Armor Class e Initiative
  int armorClass;
  int initiative;
  int speed;

  // Status
  StatusEffect statusEffect;
  bool isAlive;

  // Inventario base (slot)
  List<InventoryItem> inventory;

  Character({
    required this.id,
    required this.name,
    required this.characterClass,
    required this.imagePath,
    required this.avatarPath,
    required this.strength,
    required this.dexterity,
    required this.constitution,
    required this.intelligence,
    required this.wisdom,
    required this.charisma,
    required this.maxHp,
    required this.currentHp,
    required this.maxMana,
    required this.currentMana,
    this.level = 1,
    this.experience = 0,
    this.experienceToNextLevel = 100,
    this.armorClass = 10,
    this.initiative = 0,
    this.speed = 30,
    this.statusEffect = StatusEffect.none,
    this.isAlive = true,
    List<InventoryItem>? inventory,
  }) : inventory = inventory ?? [];

  // Modificatore D&D: (stat - 10) / 2
  int get strModifier => (strength - 10) ~/ 2;
  int get dexModifier => (dexterity - 10) ~/ 2;
  int get conModifier => (constitution - 10) ~/ 2;
  int get intModifier => (intelligence - 10) ~/ 2;
  int get wisModifier => (wisdom - 10) ~/ 2;
  int get chaModifier => (charisma - 10) ~/ 2;

  // Percentuale HP e Mana
  double get hpPercent => currentHp / maxHp;
  double get manaPercent => maxMana > 0 ? currentMana / maxMana : 0;

  // Colore HP in base alla percentuale
  Color get hpColor {
    if (hpPercent > 0.5) return const Color(0xFF4CAF50);
    if (hpPercent > 0.25) return const Color(0xFFFFC107);
    return const Color(0xFFF44336);
  }

  // Classe in stringa
  String get classString {
    switch (characterClass) {
      case CharacterClass.warrior: return 'Guerriero';
      case CharacterClass.mage: return 'Mago';
      case CharacterClass.rogue: return 'Ladro';
      case CharacterClass.cleric: return 'Chierico';
      case CharacterClass.ranger: return 'Ranger';
      case CharacterClass.warlock: return 'Maga Oscura';
    }
  }

  Color get classColor {
    switch (characterClass) {
      case CharacterClass.warrior: return const Color(0xFFE57373);
      case CharacterClass.mage: return const Color(0xFF9C27B0);
      case CharacterClass.rogue: return const Color(0xFF4CAF50);
      case CharacterClass.cleric: return const Color(0xFFFFC107);
      case CharacterClass.ranger: return const Color(0xFF66BB6A);  // verde bosco
      case CharacterClass.warlock: return const Color(0xFF7B1FA2); // viola oscuro
    }
  }

  // Infliggi danno
  DamageResult takeDamage(int amount, {String source = 'nemico'}) {
    if (!isAlive) return DamageResult(damage: 0, wasFatal: false, message: '$name è già caduto!');
    
    final actualDamage = (amount - _getDamageReduction()).clamp(1, 999);
    currentHp = (currentHp - actualDamage).clamp(0, maxHp);
    
    if (currentHp == 0) {
      isAlive = false;
      return DamageResult(
        damage: actualDamage,
        wasFatal: true,
        message: '$name subisce $actualDamage danni da $source ed è caduto!',
      );
    }
    
    return DamageResult(
      damage: actualDamage,
      wasFatal: false,
      message: '$name subisce $actualDamage danni da $source. HP: $currentHp/$maxHp',
    );
  }

  // Cura HP
  HealResult heal(int amount, {String source = 'cura'}) {
    if (!isAlive) return HealResult(healed: 0, message: '$name non può essere curato mentre è caduto!');
    
    final actualHeal = amount.clamp(0, maxHp - currentHp);
    currentHp = (currentHp + actualHeal).clamp(0, maxHp);
    
    return HealResult(
      healed: actualHeal,
      message: '$name recupera $actualHeal HP da $source. HP: $currentHp/$maxHp',
    );
  }

  // Usa mana
  bool useMana(int amount) {
    if (currentMana < amount) return false;
    currentMana -= amount;
    return true;
  }

  // Ripristina mana
  void restoreMana(int amount) {
    currentMana = (currentMana + amount).clamp(0, maxMana);
  }

  // Riposo breve (recupera meta HP e mana)
  void shortRest() {
    final healAmount = maxHp ~/ 4;
    currentHp = (currentHp + healAmount).clamp(0, maxHp);
    currentMana = (currentMana + maxMana ~/ 3).clamp(0, maxMana);
    if (!isAlive && currentHp > 0) isAlive = true;
  }

  // Riposo lungo (recupero completo)
  void longRest() {
    currentHp = maxHp;
    currentMana = maxMana;
    statusEffect = StatusEffect.none;
    if (!isAlive) isAlive = true;
  }

  // Riduzione danni da armatura
  int _getDamageReduction() {
    return (armorClass - 10).clamp(0, 10);
  }

  // Guadagna XP e livella
  LevelUpResult gainExperience(int amount) {
    experience += amount;
    if (experience >= experienceToNextLevel) {
      return _levelUp();
    }
    return LevelUpResult(leveledUp: false, message: '$name guadagna $amount XP.');
  }

  LevelUpResult _levelUp() {
    level++;
    experience -= experienceToNextLevel;
    experienceToNextLevel = (experienceToNextLevel * 1.5).toInt();
    
    // Bonus per livello
    final hpBonus = constitution ~/ 4 + 4;
    maxHp += hpBonus;
    currentHp = maxHp;
    
    if (characterClass == CharacterClass.mage || characterClass == CharacterClass.cleric) {
      maxMana += 8;
      currentMana = maxMana;
    }
    
    return LevelUpResult(
      leveledUp: true,
      message: '🎉 $name è salito al livello $level! +$hpBonus HP massimi!',
      newLevel: level,
    );
  }

  // Applica effetto status
  void applyStatus(StatusEffect effect) {
    statusEffect = effect;
  }

  // Processa effetto status (chiamato ogni turno)
  String? processStatusEffect() {
    switch (statusEffect) {
      case StatusEffect.poisoned:
        final dmg = (maxHp * 0.05).ceil();
        currentHp = (currentHp - dmg).clamp(0, maxHp);
        if (currentHp == 0) isAlive = false;
        return '☠️ $name subisce $dmg danni dal veleno!';
      case StatusEffect.burning:
        final dmg = (maxHp * 0.08).ceil();
        currentHp = (currentHp - dmg).clamp(0, maxHp);
        if (currentHp == 0) isAlive = false;
        return '🔥 $name subisce $dmg danni dalle fiamme!';
      case StatusEffect.blessed:
        final heal = (maxHp * 0.03).ceil();
        currentHp = (currentHp + heal).clamp(0, maxHp);
        return '✨ $name recupera $heal HP grazie alla benedizione!';
      default:
        return null;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'class': characterClass.name,
    'level': level,
    'currentHp': currentHp,
    'maxHp': maxHp,
    'currentMana': currentMana,
    'maxMana': maxMana,
    'strength': strength,
    'dexterity': dexterity,
    'constitution': constitution,
    'intelligence': intelligence,
    'wisdom': wisdom,
    'charisma': charisma,
    'armorClass': armorClass,
    'statusEffect': statusEffect.name,
  };
}

class DamageResult {
  final int damage;
  final bool wasFatal;
  final String message;
  DamageResult({required this.damage, required this.wasFatal, required this.message});
}

class HealResult {
  final int healed;
  final String message;
  HealResult({required this.healed, required this.message});
}

class LevelUpResult {
  final bool leveledUp;
  final String message;
  final int? newLevel;
  LevelUpResult({required this.leveledUp, required this.message, this.newLevel});
}

class InventoryItem {
  final String id;
  final String name;
  final String description;
  final String icon;
  final ItemType type;
  final int? healAmount;
  final int? manaAmount;
  final int? damageBonus;
  int quantity;

  InventoryItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.type,
    this.healAmount,
    this.manaAmount,
    this.damageBonus,
    this.quantity = 1,
  });
}

enum ItemType { weapon, armor, potion, scroll, misc }