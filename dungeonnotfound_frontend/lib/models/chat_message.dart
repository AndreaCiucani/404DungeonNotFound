enum MessageType { player, master, system, combat, levelUp }

class ChatMessage {
  final String id;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final String? characterName;
  final String? characterAvatar;
  final bool isLoading;

  ChatMessage({
    required this.id,
    required this.content,
    required this.type,
    DateTime? timestamp,
    this.characterName,
    this.characterAvatar,
    this.isLoading = false,
  }) : timestamp = timestamp ?? DateTime.now();

  ChatMessage copyWith({
    String? content,
    bool? isLoading,
  }) {
    return ChatMessage(
      id: id,
      content: content ?? this.content,
      type: type,
      timestamp: timestamp,
      characterName: characterName,
      characterAvatar: characterAvatar,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}