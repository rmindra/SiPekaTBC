import 'package:sipekatbc/models/chat_limit_info_model.dart';
import 'package:sipekatbc/models/chat_message_model.dart';

class ChatbotReply {
  final ChatMessage? message;
  final ChatLimitInfo? limitInfo;

  const ChatbotReply({this.message, this.limitInfo});

  bool get hasMessage => message != null;
  bool get hasLimitInfo => limitInfo != null;

  bool get isBlocked => limitInfo?.isBlocked ?? false;
}
