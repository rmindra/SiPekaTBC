enum MessageSource { user, faq, geminiAi }

class ChatMessage {
  final String id;
  final String message;
  final String sender; // 'user' atau 'bot'
  final DateTime timestamp;
  final MessageSource source;
  final bool isLoading;

  ChatMessage({
    required this.id,
    required this.message,
    required this.sender,
    required this.timestamp,
    required this.source,
    this.isLoading = false,
  });

  factory ChatMessage.user({
    required String message,
    required DateTime timestamp,
  }) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      message: message,
      sender: 'user',
      timestamp: timestamp,
      source: MessageSource.user,
      isLoading: false,
    );
  }

  factory ChatMessage.bot({
    required String message,
    required DateTime timestamp,
    required MessageSource source,
  }) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      message: message,
      sender: 'bot',
      timestamp: timestamp,
      source: source,
      isLoading: false,
    );
  }

  factory ChatMessage.loading() {
    return ChatMessage(
      id: 'loading_${DateTime.now().millisecondsSinceEpoch}',
      message: '',
      sender: 'bot',
      timestamp: DateTime.now(),
      source: MessageSource.user,
      isLoading: true,
    );
  }

  ChatMessage copyWith({
    String? id,
    String? message,
    String? sender,
    DateTime? timestamp,
    MessageSource? source,
    bool? isLoading,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      message: message ?? this.message,
      sender: sender ?? this.sender,
      timestamp: timestamp ?? this.timestamp,
      source: source ?? this.source,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'message': message,
      'sender': sender,
      'timestamp': timestamp.toIso8601String(),
      'source': source.name,
      'isLoading': isLoading,
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final sourceName = json['source']?.toString() ?? MessageSource.user.name;
    final source = MessageSource.values.firstWhere(
      (value) => value.name == sourceName,
      orElse: () => MessageSource.user,
    );

    return ChatMessage(
      id:
          json['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      message: json['message']?.toString() ?? '',
      sender: json['sender']?.toString() ?? 'user',
      timestamp:
          DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      source: source,
      isLoading: json['isLoading'] == true,
    );
  }
}
