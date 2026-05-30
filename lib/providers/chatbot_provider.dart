import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sipekatbc/models/chat_limit_info_model.dart';
import 'package:sipekatbc/models/chat_message_model.dart';
import 'package:sipekatbc/service/chatbot_service.dart';
import 'dart:convert';

const _chatHistoryStorageKey = 'chat_messages_history';

// Provider untuk ChatbotService
final chatbotServiceProvider = Provider((ref) => ChatbotService());

// Provider untuk daftar pesan chat (State Management)
final chatMessagesProvider =
    NotifierProvider<ChatMessagesNotifier, List<ChatMessage>>(() {
      return ChatMessagesNotifier();
    });

/// Status limit chatbot yang ditampilkan di UI.
final chatLimitInfoProvider =
    NotifierProvider<ChatLimitInfoNotifier, ChatLimitInfo?>(() {
      return ChatLimitInfoNotifier();
    });

final chatRequestInProgressProvider =
    NotifierProvider<ChatRequestInProgressNotifier, bool>(() {
      return ChatRequestInProgressNotifier();
    });

class ChatLimitInfoNotifier extends Notifier<ChatLimitInfo?> {
  @override
  ChatLimitInfo? build() => null;

  void clear() {
    state = null;
  }
}

class ChatRequestInProgressNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setInProgress(bool value) {
    state = value;
  }
}

// Notifier untuk manage state pesan chat
class ChatMessagesNotifier extends Notifier<List<ChatMessage>> {
  late ChatbotService _chatbotService;
  bool _hasLoadedPersistedMessages = false;

  @override
  List<ChatMessage> build() {
    _chatbotService = ref.watch(chatbotServiceProvider);
    return [];
  }

  Future<void> loadPersistedMessages() async {
    if (_hasLoadedPersistedMessages) return;
    _hasLoadedPersistedMessages = true;

    final prefs = await SharedPreferences.getInstance();
    final rawMessages = prefs.getString(_chatHistoryStorageKey);
    if (rawMessages == null || rawMessages.isEmpty) return;

    try {
      final decoded = jsonDecode(rawMessages);
      if (decoded is! List) return;

      final restoredMessages = decoded
          .whereType<Map>()
          .map((item) => ChatMessage.fromJson(Map<String, dynamic>.from(item)))
          .where((message) => !message.isLoading)
          .toList();

      if (restoredMessages.isNotEmpty) {
        state = restoredMessages;
      }
    } catch (e) {
      print('[CHAT] Failed to load persisted messages: $e');
    }
  }

  Future<void> _persistMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final messagesToStore = state
        .where((message) => !message.isLoading)
        .toList();

    if (messagesToStore.isEmpty) {
      await prefs.remove(_chatHistoryStorageKey);
      return;
    }

    final encoded = jsonEncode(
      messagesToStore.map((message) => message.toJson()).toList(),
    );
    await prefs.setString(_chatHistoryStorageKey, encoded);
  }

  /// Tambahkan pesan user dan dapatkan respons bot
  Future<bool> sendMessage(String message) async {
    final inProgressNotifier = ref.read(chatRequestInProgressProvider.notifier);
    if (inProgressNotifier.state) {
      return false;
    }

    inProgressNotifier.setInProgress(true);

    // 1. Tambahkan pesan user ke daftar
    final userMessage = ChatMessage.user(
      message: message,
      timestamp: DateTime.now(),
    );

    state = [...state, userMessage];

    // 2. Tampilkan loading indicator
    final loadingMessage = ChatMessage.loading();
    state = [...state, loadingMessage];

    try {
      // 3. Dapatkan respons bot (FAQ atau Gemini)
      final reply = await _chatbotService.processMessage(message);
      final botResponse = reply.message;

      if (reply.message?.source == MessageSource.faq) {
        ref.read(chatLimitInfoProvider.notifier).state = null;
      } else if (reply.limitInfo != null) {
        ref.read(chatLimitInfoProvider.notifier).state = reply.limitInfo;
      }

      // 4. Hapus loading indicator dan tambahkan respons bot
      state = state.where((msg) => !msg.isLoading).toList();
      if (botResponse != null) {
        state = [...state, botResponse];
      }

      await _persistMessages();

      // 5. Simpan ke database (TODO SB-30)
      if (botResponse != null) {
        await _chatbotService.saveChatToDatabase(userMessage, botResponse);
      }
      return true;
    } catch (e) {
      print('[PROVIDER] Error: $e');
      // Hapus loading indicator jika ada error
      state = state.where((msg) => !msg.isLoading).toList();

      // Tampilkan error message
      state = [
        ...state,
        ChatMessage.bot(
          message: 'Maaf, terjadi kesalahan. Silakan coba lagi.',
          timestamp: DateTime.now(),
          source: MessageSource.user,
        ),
      ];
      await _persistMessages();
      return true;
    } finally {
      inProgressNotifier.setInProgress(false);
    }
  }

  /// Clear semua pesan (reset chat)
  void clearMessages() {
    state = [];
    ref.read(chatLimitInfoProvider.notifier).state = null;
    SharedPreferences.getInstance().then(
      (prefs) => prefs.remove(_chatHistoryStorageKey),
    );
  }

  /// Tambahkan initial greeting message
  void addInitialGreeting() {
    if (state.isEmpty) {
      state = [
        ChatMessage.bot(
          message:
              'Halo! Saya SiPeka. Ada yang ingin kamu tanyakan seputar TBC hari ini?',
          timestamp: DateTime.now(),
          source: MessageSource.user,
        ),
      ];
      _persistMessages();
    }
  }
}
