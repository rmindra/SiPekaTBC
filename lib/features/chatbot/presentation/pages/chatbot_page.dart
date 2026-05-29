import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sipekatbc/core/constants/app_colors.dart';
import 'package:sipekatbc/models/chat_message_model.dart';
import 'package:sipekatbc/providers/chatbot_provider.dart';
import 'package:intl/intl.dart';

class _FaqQuickReplySection {
  final String title;
  final List<String> questions;

  const _FaqQuickReplySection({required this.title, required this.questions});
}

const _faqQuickReplySections = [
  _FaqQuickReplySection(
    title: 'Kenali Gejala',
    questions: [
      'Apa saja gejala awal TBC?',
      'Kapan batuk perlu dicurigai TBC?',
      'Apakah TBC bisa tanpa batuk?',
    ],
  ),
  _FaqQuickReplySection(
    title: 'Cara Penularan',
    questions: [
      'TBC menular lewat apa?',
      'Apakah TBC menular lewat sentuhan?',
      'Siapa yang paling berisiko tertular TBC?',
    ],
  ),
  _FaqQuickReplySection(
    title: 'Mitos vs Fakta',
    questions: [
      'Apakah semua batuk lama itu TBC?',
      'Benarkah TBC pasti menurun dari orang tua?',
      'Apakah TBC bisa sembuh total?',
    ],
  ),
  _FaqQuickReplySection(
    title: 'Pencegahan',
    questions: [
      'Bagaimana cara mencegah TBC?',
      'Apakah vaksin BCG bisa mencegah TBC?',
      'Apa yang harus dilakukan jika kontak dengan pasien TBC?',
    ],
  ),
];

class ChatbotPage extends ConsumerStatefulWidget {
  const ChatbotPage({super.key});

  @override
  ConsumerState<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends ConsumerState<ChatbotPage> {
  late TextEditingController _messageController;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _scrollController = ScrollController();

    // Initialize greeting message
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatMessagesProvider.notifier).addInitialGreeting();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider);

    // Auto scroll ketika ada pesan baru
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: _buildAppBar(context),
      body: Column(
        children: [
          // Chat Messages Area with FAQ quick replies as header so entire view scrolls
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(20),
              itemCount: messages.isEmpty ? 2 : messages.length + 1,
              itemBuilder: (context, index) {
                // Header: FAQ quick replies
                if (index == 0) {
                  // Constrain quick replies height so it won't push chat out of view.
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      // adjust max height as needed for your design
                      height: 160,
                      child: SingleChildScrollView(
                        child: _buildFaqQuickReplies(),
                      ),
                    ),
                  );
                }

                // If no messages, show empty state below quick replies
                if (messages.isEmpty) {
                  return _buildEmptyState();
                }

                final message = messages[index - 1];

                // Tambahkan date badge jika hari berbeda
                List<Widget> children = [];
                if (index == 1 ||
                    !_isSameDay(
                      messages[index - 2].timestamp,
                      message.timestamp,
                    )) {
                  children.add(_buildDateBadge(message.timestamp));
                  children.add(const SizedBox(height: 20));
                }

                if (message.isLoading) {
                  children.add(_buildLoadingBubble());
                } else if (message.sender == 'user') {
                  children.add(_buildUserMessage(message));
                } else {
                  children.add(_buildBotMessage(message));
                }

                children.add(const SizedBox(height: 16));

                return Column(children: children);
              },
            ),
          ),

          // Bottom Input Area
          _buildBottomInputArea(),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.smart_toy, size: 64, color: AppColors.grayIcon),
          const SizedBox(height: 16),
          const Text(
            'Mulai obrolan dengan Dr. Peka',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tanyakan tentang TBC dan kesehatan Anda',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.primaryGreen),
        onPressed: () => context.pop(),
      ),
      centerTitle: true,
      titleSpacing: 0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Dr. Peka',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4CAF50),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Online',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: const [SizedBox(width: 48)],
    );
  }

  Widget _buildDateBadge(DateTime date) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFEBEBEB),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          _formatDate(date),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _buildBotMessage(ChatMessage message) {
    String sourceLabel = '';
    Color sourceColor = AppColors.primaryGreen;

    switch (message.source) {
      case MessageSource.faq:
        sourceLabel = ' 📚 FAQ';
        sourceColor = Color(0xFF4CAF50);
        break;
      case MessageSource.geminiAi:
        sourceLabel = ' ✨ Gemini AI';
        sourceColor = Color(0xFF9C27B0);
        break;
      default:
        sourceLabel = '';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Avatar Bot
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: AppColors.primaryGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.smart_toy, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 8),
        // Bubble Pesan
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.primaryGreen,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: Text(
                  message.message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    _formatTime(message.timestamp),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (sourceLabel.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      sourceLabel,
                      style: TextStyle(
                        fontSize: 10,
                        color: sourceColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 40),
      ],
    );
  }

  Widget _buildUserMessage(ChatMessage message) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 60),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFFE2E6E9),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(4),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: Text(
                  message.message,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatTime(message.timestamp),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingBubble() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: AppColors.primaryGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.smart_toy, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Dr. Peka sedang berpikir...',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 40),
      ],
    );
  }

  Widget _buildBottomInputArea() {
    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.grayForm.withValues(alpha: 0.5)),
        ),
      ),
      child: Column(
        children: [
          // Disclaimer
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'SiPeka bukan pengganti diagnosis dokter. Segera kunjungi\npuskesmas jika gejala memburuk.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 16),

          // Input Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Consumer(
              builder: (context, watch, _) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F6F6),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: AppColors.grayForm),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                keyboardType: TextInputType.multiline,
                                textInputAction: TextInputAction.newline,
                                minLines: 1,
                                maxLines: 4,
                                textAlignVertical: TextAlignVertical.top,
                                decoration: const InputDecoration(
                                  hintText: 'Ketik pertanyaanmu di sini...',
                                  hintStyle: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: _handleSendMessage,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryGreen,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.send,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqQuickReplies() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _faqQuickReplySections.map((section) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: section.questions
                      .map((question) => _buildFaqChip(question))
                      .toList(),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFaqChip(String question) {
    return InkWell(
      onTap: () => _sendQuickQuestion(question),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppColors.primaryGreen.withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          question,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.primaryGreen,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  void _handleSendMessage([String? value]) {
    final message = _messageController.text.trim();
    if (message.isNotEmpty) {
      _messageController.clear();
      ref.read(chatMessagesProvider.notifier).sendMessage(message);
    }
  }

  void _sendQuickQuestion(String question) {
    _messageController.text = question;
    FocusScope.of(context).unfocus();
    _handleSendMessage();
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  String _formatDate(DateTime date) {
    if (_isSameDay(date, DateTime.now())) {
      return 'Hari ini';
    }
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    if (_isSameDay(date, yesterday)) {
      return 'Kemarin';
    }
    return DateFormat('d MMM yyyy').format(date);
  }

  String _formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }
}
