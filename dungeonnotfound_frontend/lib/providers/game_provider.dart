import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/character.dart';
import '../models/chat_message.dart';
import '../models/party_data.dart';

class GameProvider extends ChangeNotifier {
  List<Character> _party = PartyData.defaultParty();

  // Personaggio nella scheda DESTRA (stats/zaino/abilità)
  int _selectedIndex = 0;

  // Personaggio che PARLA in chat — completamente indipendente
  int _activeSpeakerIndex = 0;

  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isCombatMode = false;
  int _currentTurn = 0;

  List<Character> get party => _party;

  int get selectedIndex => _selectedIndex;
  Character get selectedCharacter => _party[_selectedIndex];

  int get activeSpeakerIndex => _activeSpeakerIndex;
  Character get activeSpeaker => _party[_activeSpeakerIndex];

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isCombatMode => _isCombatMode;
  int get currentTurn => _currentTurn;

  // Seleziona personaggio per la scheda destra — NON tocca il parlante
  void selectCharacter(int index) {
    _selectedIndex = index;
    notifyListeners();
  }

  // Seleziona chi parla in chat — NON tocca la scheda destra
  void selectSpeaker(int index) {
    _activeSpeakerIndex = index;
    notifyListeners();
  }

  // ---- DAMAGE & HEAL ----

  void dealDamage(String characterId, int amount, {String source = 'nemico'}) {
    final char = _getCharacterById(characterId);
    if (char == null) return;
    final result = char.takeDamage(amount, source: source);
    _addCombatMessage(result.message, wasFatal: result.wasFatal);
    notifyListeners();
  }

  void healCharacter(String characterId, int amount, {String source = 'cura magica'}) {
    final char = _getCharacterById(characterId);
    if (char == null) return;
    final result = char.heal(amount, source: source);
    _addCombatMessage('💚 ${result.message}');
    notifyListeners();
  }

  void useItem(String characterId, InventoryItem item) {
    final char = _getCharacterById(characterId);
    if (char == null) return;

    String message = '';
    bool used = false;

    switch (item.type) {
      case ItemType.potion:
        if (item.healAmount != null && item.healAmount! > 0) {
          final result = char.heal(item.healAmount!, source: item.name);
          message = '🧪 ${result.message}';
          used = true;
        } else if (item.manaAmount != null && item.manaAmount! > 0) {
          char.restoreMana(item.manaAmount!);
          message = '💙 ${char.name} usa ${item.name} e recupera ${item.manaAmount} Mana!';
          used = true;
        }
        break;
      case ItemType.scroll:
        message = '📜 ${char.name} usa ${item.name}!';
        used = true;
        break;
      default:
        message = '${char.name} usa ${item.name}.';
    }

    if (used && item.quantity > 1) {
      item.quantity--;
    } else if (used) {
      char.inventory.remove(item);
    }

    if (message.isNotEmpty) _addCombatMessage(message);
    notifyListeners();
  }

  void shortRest() {
    for (final char in _party) char.shortRest();
    _addSystemMessage('🌙 Il party si riposa brevemente. HP e Mana parzialmente recuperati.');
    notifyListeners();
  }

  void longRest() {
    for (final char in _party) char.longRest();
    _addSystemMessage('🌅 Il party ha riposato a lungo. HP e Mana completamente recuperati!');
    notifyListeners();
  }

  void grantExperience(int amount) {
    for (final char in _party) {
      final result = char.gainExperience(amount);
      if (result.leveledUp) _addLevelUpMessage(result.message);
    }
    _addSystemMessage('✨ Il party guadagna $amount punti esperienza!');
    notifyListeners();
  }

  void applyStatusToCharacter(String characterId, StatusEffect effect) {
    final char = _getCharacterById(characterId);
    if (char == null) return;
    char.applyStatus(effect);
    _addCombatMessage('⚠️ ${char.name} è ${_statusEffectName(effect)}!');
    notifyListeners();
  }

  void processStatusEffects() {
    for (final char in _party) {
      final msg = char.processStatusEffect();
      if (msg != null) _addCombatMessage(msg);
    }
    notifyListeners();
  }

  // ---- CHAT ----

  void addPlayerMessage(String content, String characterId) {
    final char = _getCharacterById(characterId);
    _messages.add(ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      type: MessageType.player,
      characterName: char?.name,
      characterAvatar: char?.avatarPath,
      characterClass: char?.classString,
      characterColor: char?.classColor,
    ));
    notifyListeners();
  }

  void addMasterMessage(String content) {
    _messages.removeWhere((m) => m.isLoading);
    _messages.add(ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      type: MessageType.master,
    ));
    _isLoading = false;
    notifyListeners();
  }

  void setLoading(bool loading) {
    if (loading) {
      _messages.removeWhere((m) => m.isLoading);
      _messages.add(ChatMessage(
        id: 'loading',
        content: '',
        type: MessageType.master,
        isLoading: true,
      ));
    } else {
      _messages.removeWhere((m) => m.isLoading);
    }
    _isLoading = loading;
    notifyListeners();
  }

  void _addCombatMessage(String content, {bool wasFatal = false}) {
    _messages.add(ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      type: MessageType.combat,
    ));
  }

  void _addSystemMessage(String content) {
    _messages.add(ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      type: MessageType.system,
    ));
  }

  void _addLevelUpMessage(String content) {
    _messages.add(ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      type: MessageType.levelUp,
    ));
  }

  Character? _getCharacterById(String id) {
    try {
      return _party.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  String _statusEffectName(StatusEffect effect) {
    switch (effect) {
      case StatusEffect.poisoned: return 'avvelenato';
      case StatusEffect.burning: return 'in fiamme';
      case StatusEffect.frozen: return 'congelato';
      case StatusEffect.blessed: return 'benedetto';
      case StatusEffect.cursed: return 'maledetto';
      default: return 'normale';
    }
  }

  String buildPartyContext() {
    final buffer = StringBuffer();
    buffer.writeln('=== STATO DEL PARTY ===');
    for (final char in _party) {
      buffer.writeln(
        '${char.name} (${char.classString}, Lv.${char.level}): '
        'HP ${char.currentHp}/${char.maxHp}, '
        'Mana ${char.currentMana}/${char.maxMana}, '
        'CA ${char.armorClass}'
        '${char.statusEffect != StatusEffect.none ? ", Status: ${char.statusEffect.name}" : ""}'
        '${!char.isAlive ? " [CADUTO]" : ""}',
      );
    }
    buffer.writeln('======================');
    return buffer.toString();
  }
}
