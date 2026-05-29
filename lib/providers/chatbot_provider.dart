import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sipekatbc/models/chat_message_model.dart';
import 'package:sipekatbc/service/chatbot_service.dart';

// Provider untuk ChatbotService
final chatbotServiceProvider = Provider((ref) => ChatbotService());

// Provider untuk daftar pesan chat (State Management)
final chatMessagesProvider =
    NotifierProvider<ChatMessagesNotifier, List<ChatMessage>>(() {
  return ChatMessagesNotifier();
});

// Notifier untuk manage state pesan chat
class ChatMessagesNotifier extends Notifier<List<ChatMessage>> {
  late ChatbotService _chatbotService;

  @override
  List<ChatMessage> build() {
    _chatbotService = ref.watch(chatbotServiceProvider);
    return [];
  }

  /// Tambahkan pesan user dan dapatkan respons bot
  Future<void> sendMessage(String message) async {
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
      final botResponse = await _chatbotService.processMessage(message);

      // 4. Hapus loading indicator dan tambahkan respons bot
      state = state.where((msg) => !msg.isLoading).toList();
      state = [...state, botResponse];

      // 5. Simpan ke database (TODO SB-30)
      await _chatbotService.saveChatToDatabase(userMessage, botResponse);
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
        )
      ];
    }
  }

  /// Clear semua pesan (reset chat)
  void clearMessages() {
    state = [];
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
    }
  }
}

