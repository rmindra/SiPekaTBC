import 'package:sipekatbc/models/chat_message_model.dart';
import 'package:sipekatbc/service/supabase_client.dart';

const double faqConfidenceThreshold = 0.7;

class ChatbotService {
  /// Menangani hybrid chatbot flow:
  /// 1. Pertama cek FAQ pakai RPC 'match_faq'
  /// 2. Jika tidak ada/confidence rendah, panggil Gemini Edge Function
  Future<ChatMessage> processMessage(String userMessage) async {
    try {
      print('[CHATBOT] Processing message: $userMessage');

      // Step 1: Cek FAQ terlebih dahulu
      print('[CHATBOT] Checking FAQ...');
      final faqResult = await _matchFAQ(userMessage);

      if (faqResult != null) {
        final answer = faqResult['answer'] ?? '';
        final confidence = faqResult['confidence'] ?? 0.0;

        if (confidence >= faqConfidenceThreshold && answer.isNotEmpty) {
          print(
              '[CHATBOT] FAQ match found! Confidence: $confidence, Answer: $answer');
          return ChatMessage.bot(
            message: answer,
            timestamp: DateTime.now(),
            source: MessageSource.faq,
          );
        }
      }

      // Step 2: Jika FAQ tidak cocok/kosong, gunakan Gemini sebagai fallback
      print('[CHATBOT] No suitable FAQ found. Falling back to Gemini...');
      return await _getGeminiResponse(userMessage);
    } catch (e) {
      print('[CHATBOT] Error: $e');
      return ChatMessage.bot(
        message: 'Maaf, terjadi kesalahan. Silakan coba lagi nanti.',
        timestamp: DateTime.now(),
        source: MessageSource.user,
      );
    }
  }

  /// Memanggil RPC 'match_faq' untuk mencari jawaban di FAQ database
  Future<Map<String, dynamic>?> _matchFAQ(String userMessage) async {
    try {
      final response = await supabase.rpc(
        'match_faq',
        params: {'query_text': userMessage},
      );

      if (response != null && response is Map) {
        return {
          'answer': response['answer'] ?? '',
          'confidence': (response['similarity'] ?? 0.0) as double,
        };
      }

      return null;
    } catch (e) {
      print('[FAQ] Error calling match_faq: $e');
      return null;
    }
  }

  /// Memanggil Edge Function 'gemini-chat' untuk mendapatkan respons dari Gemini 1.5 Flash
  Future<ChatMessage> _getGeminiResponse(String userMessage) async {
    try {
      print('[GEMINI] Invoking gemini-chat edge function...');

      final response = await supabase.functions.invoke(
        'gemini-chat',
        body: {'message': userMessage},
      );

      final String geminiAnswer = response.data['reply'] ?? 'Maaf, tidak ada respons.';
      print('[GEMINI] Response received: $geminiAnswer');

      return ChatMessage.bot(
        message: geminiAnswer,
        timestamp: DateTime.now(),
        source: MessageSource.geminiAi,
      );
    } catch (e) {
      print('[GEMINI] Error calling gemini-chat: $e');
      return ChatMessage.bot(
        message:
            'Maaf, Dr. Peka sedang tidak tersedia. Silakan coba lagi nanti.',
        timestamp: DateTime.now(),
        source: MessageSource.user,
      );
    }
  }

  /// TODO SB-30: Simpan chat ke database dengan source info
  Future<void> saveChatToDatabase(ChatMessage userMessage, ChatMessage botResponse) async {
    try {
      print('[DB] Saving chat to database...');
      print('[DB] User message: ${userMessage.message}');
      print('[DB] Bot response from ${botResponse.source}: ${botResponse.message}');

      // Implementasi penyimpanan ke database akan dilakukan di SB-30
      // Gunakan kolom 'source' untuk menyimpan MessageSource (faq, gemini_ai, etc)
    } catch (e) {
      print('[DB] Error saving chat: $e');
    }
  }
}
