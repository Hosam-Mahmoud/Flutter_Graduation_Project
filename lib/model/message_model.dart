import 'package:flutter/foundation.dart';

@immutable
enum MessageStatus { 
  sent, delivered, read,
}

@immutable
class MessageModel {
  final String senderId;
  final String receiverId;
  final String messageText;
  final String timestamp;
  final MessageStatus status;
  final List<String> readBy;
  final String? messageId;
  final Map<String, String> reactions; 

  const MessageModel({
    required this.senderId,
    required this.receiverId,
    required this.messageText,
    required this.timestamp,
    this.status = MessageStatus.sent,
    this.readBy = const [],
    this.messageId,
    this.reactions = const {},
  });

  MessageModel copyWith({
    String? senderId,
    String? receiverId,
    String? messageText,
    String? timestamp,
    MessageStatus? status,
    List<String>? readBy,
    String? messageId,
    Map<String, String>? reactions,
  }) {
    return MessageModel(
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      messageText: messageText ?? this.messageText,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      readBy: readBy ?? this.readBy,
      messageId: messageId ?? this.messageId,
      reactions: reactions ?? this.reactions,
    );
  }

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      senderId: json['senderId'] as String,
      receiverId: json['receiverId'] as String,
      messageText: json['messageText'] as String,
      timestamp: json['timestamp'] as String,
      status: MessageStatus.values.byName(json['status'] as String? ?? 'sent'),
      readBy: List<String>.from(json['readBy'] ?? []),
      messageId: json['messageId'] as String?,
      reactions: Map<String, String>.from(json['reactions'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'senderId': senderId,
      'receiverId': receiverId,
      'messageText': messageText,
      'timestamp': timestamp,
      'status': status.name,
      'readBy': readBy,
      'reactions': reactions,
    };
    
    if (messageId != null && messageId!.isNotEmpty) {
      map['messageId'] = messageId;
    }
    
    return map;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is MessageModel &&
        other.senderId == senderId &&
        other.receiverId == receiverId &&
        other.messageText == messageText &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode {
    return Object.hash(
      senderId,
      receiverId,
      messageText,
      timestamp,
    );
  }

  @override
  String toString() {
    return 'MessageModel{senderId: $senderId, receiverId: $receiverId, messageText: $messageText, timestamp: $timestamp, status: $status, messageId: $messageId, reactions: $reactions}';
  }
}