import 'package:sipekatbc/models/chat_message_model.dart';
import 'package:sipekatbc/models/chat_limit_info_model.dart';
import 'package:sipekatbc/models/chatbot_reply_model.dart';
import 'package:sipekatbc/service/supabase_client.dart';

const double faqConfidenceThreshold = 0.7;

class ChatbotService {
  /// Ambil dan konsumsi kuota chat dari server sebelum proses chat dimulai.
  Future<ChatLimitInfo> consumeChatQuota() async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) {
        return ChatLimitInfo.blocked(
          message: 'Silakan login dulu untuk memakai fitur chat.',
        );
      }

      final response = await supabase.rpc('consume_chat_quota');
      return ChatLimitInfo.fromRpc(response);
    } catch (e) {
      print('[LIMIT] Error checking quota: $e');
      return ChatLimitInfo.blocked(
        message: 'Gagal mengecek limit chat. Silakan coba lagi nanti.',
      );
    }
  }

  /// Menangani hybrid chatbot flow:
  /// 1. Pertama cek FAQ pakai RPC 'match_faq'
  /// 2. Jika tidak ada/confidence rendah, cek kuota lalu panggil Gemini Edge Function
  Future<ChatbotReply> processMessage(String userMessage) async {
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
            '[CHATBOT] FAQ match found! Confidence: $confidence, Answer: $answer',
          );
          return ChatbotReply(
            message: ChatMessage.bot(
              message: answer,
              timestamp: DateTime.now(),
              source: MessageSource.faq,
            ),
          );
        }
      }

      // Step 2: Jika FAQ tidak cocok/kosong, cek kuota Gemini dulu.
      print(
        '[CHATBOT] No suitable FAQ found. Checking bot quota before Gemini...',
      );
      final limitInfo = await consumeChatQuota();
      if (!limitInfo.allowed) {
        return ChatbotReply(
          message: ChatMessage.bot(
            message: limitInfo.message,
            timestamp: DateTime.now(),
            source: MessageSource.user,
          ),
          limitInfo: limitInfo,
        );
      }

      // Step 3: Jika kuota aman, gunakan Gemini sebagai fallback
      final geminiResponse = await _getGeminiResponse(userMessage);
      return ChatbotReply(message: geminiResponse, limitInfo: limitInfo);
    } catch (e) {
      print('[CHATBOT] Error: $e');
      return ChatbotReply(
        message: ChatMessage.bot(
          message: 'Maaf, terjadi kesalahan. Silakan coba lagi nanti.',
          timestamp: DateTime.now(),
          source: MessageSource.user,
        ),
      );
    }
  }

  /// Memanggil RPC 'match_faq' untuk mencari jawaban di FAQ database
  Future<Map<String, dynamic>?> _matchFAQ(String userMessage) async {
    try {
      // Try common parameter names used by the DB function.
      final paramVariants = [
        {'query_text': userMessage},
        {'user_message': userMessage},
        {'text': userMessage},
      ];

      dynamic response;
      for (final params in paramVariants) {
        try {
          print('[FAQ] Trying RPC with params: $params');
          response = await supabase.rpc('match_faq', params: params);
          print('[FAQ] RPC raw response for $params: $response');
          if (response != null) break;
        } catch (e) {
          print('[FAQ] RPC error with params $params: $e');
          // If this param name failed, try next one.
          continue;
        }
      }

      if (response == null) return null;

      // Response can be Map, List, nested List, or even a string representation.
      Map<String, dynamic>? row;
      String? extractedAnswer;
      double confidence = 0.0;

      if (response is Map) {
        row = Map<String, dynamic>.from(response);
      } else if (response is List && response.isNotEmpty) {
        final first = response.first;
        if (first is Map) {
          row = Map<String, dynamic>.from(first);
        } else if (first is List && first.length >= 2) {
          // e.g. returned as array [id, answer]
          final maybeAnswer = first[1];
          if (maybeAnswer is String) extractedAnswer = maybeAnswer;
        } else if (first is String) {
          // sometimes Postgres text output may be a tuple-like string
          final s = first;
          final m = RegExp(r"'([^']{1,})'").firstMatch(s);
          if (m != null) extractedAnswer = m.group(1);
        }
      } else if (response is String) {
        final s = response;
        final m = RegExp(r"'([^']{1,})'").firstMatch(s);
        if (m != null) extractedAnswer = m.group(1);
      }

      // If we have a row map, try to extract answer/confidence from common keys
      if (row != null) {
        if (row.containsKey('answer')) {
          final a = row['answer'];
          if (a is String) extractedAnswer = a;
        }

        // some implementations return id, answer as unnamed columns
        if (extractedAnswer == null) {
          // pick the first string-like value that looks like an answer
          for (final v in row.values) {
            if (v is String && v.trim().isNotEmpty) {
              extractedAnswer = v;
              break;
            }
            if (v is List && v.isNotEmpty && v.first is String) {
              extractedAnswer = v.first as String;
              break;
            }
          }
        }

        // confidence similarities
        final rawConf = row['similarity'] ?? row['confidence'];
        if (rawConf is num) confidence = rawConf.toDouble();
        if (rawConf is String) confidence = double.tryParse(rawConf) ?? 0.0;
      }

      if (extractedAnswer != null && extractedAnswer.isNotEmpty) {
        return {'answer': extractedAnswer, 'confidence': confidence};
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
        body: {'name': 'Functions', 'message': userMessage},
      );

      final String geminiAnswer =
          response.data['reply'] ?? 'Maaf, tidak ada respons.';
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
  Future<void> saveChatToDatabase(
    ChatMessage userMessage,
    ChatMessage botResponse,
  ) async {
    try {
      print('[DB] Saving chat to database...');
      print('[DB] User message: ${userMessage.message}');
      print(
        '[DB] Bot response from ${botResponse.source}: ${botResponse.message}',
      );

      // Implementasi penyimpanan ke database akan dilakukan di SB-30
      // Gunakan kolom 'source' untuk menyimpan MessageSource (faq, gemini_ai, etc)
    } catch (e) {
      print('[DB] Error saving chat: $e');
    }
  }
}
