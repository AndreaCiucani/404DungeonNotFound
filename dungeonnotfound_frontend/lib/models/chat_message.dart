import 'package:flutter/material.dart';

enum MessageType { player, master, system, combat, levelUp }

class ChatMessage {
  final String id;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final String? characterName;
  final String? characterAvatar;
  final String? characterClass;
  final Color? characterColor;
  final bool isLoading;

  ChatMessage({
    required this.id,
    required this.content,
    required this.type,
    DateTime? timestamp,
    this.characterName,
    this.characterAvatar,
    this.characterClass,
    this.characterColor,
    this.isLoading = false,
  }) : timestamp = timestamp ?? DateTime.now();

  ChatMessage copyWith({String? content, bool? isLoading}) {
    return ChatMessage(
      id: id,
      content: content ?? this.content,
      type: type,
      timestamp: timestamp,
      characterName: characterName,
      characterAvatar: characterAvatar,
      characterClass: characterClass,
      characterColor: characterColor,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
