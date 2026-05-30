import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sipekatbc/core/constants/app_colors.dart';
import 'package:sipekatbc/models/chat_limit_info_model.dart';
import 'package:sipekatbc/models/chat_message_model.dart';
import 'package:sipekatbc/providers/chatbot_provider.dart';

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

String? _initialQuestionForSection(String? sectionTitle) {
  final normalized = sectionTitle?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) {
    return null;
  }

  switch (normalized) {
    case 'kenali gejala':
      return 'Apa saja gejala awal TBC?';
    case 'cara penularan':
      return 'TBC menular lewat apa?';
    case 'mitos vs fakta':
      return 'Apakah semua batuk lama itu TBC?';
    case 'pencegahan':
      return 'Bagaimana cara mencegah TBC?';
    default:
      return null;
  }
}

class ChatbotPage extends ConsumerStatefulWidget {
  final String? initialFaqSection;

  const ChatbotPage({super.key, this.initialFaqSection});

  @override
  ConsumerState<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends ConsumerState<ChatbotPage> {
  late final TextEditingController _messageController;
  late final ScrollController _scrollController;
  Timer? _limitCountdownTimer;
  bool _didAutoSendInitialFaq = false;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _scrollController = ScrollController();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_didAutoSendInitialFaq) return;
      _didAutoSendInitialFaq = true;

      final initialQuestion = _initialQuestionForSection(
        widget.initialFaqSection,
      );
      final chatNotifier = ref.read(chatMessagesProvider.notifier);

      await chatNotifier.loadPersistedMessages();

      if (initialQuestion != null) {
        chatNotifier.sendMessage(initialQuestion);
      } else if (ref.read(chatMessagesProvider).isEmpty) {
        chatNotifier.addInitialGreeting();
      }
    });
  }

  @override
  void dispose() {
    _limitCountdownTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<_FaqQuickReplySection> get _orderedFaqSections {
    return _faqQuickReplySections;
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider);
    final limitInfo = ref.watch(chatLimitInfoProvider);
    final isRequestInProgress = ref.watch(chatRequestInProgressProvider);

    _syncLimitCountdown(limitInfo);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: _buildAppBar(context),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(20),
              itemCount: messages.isEmpty ? 2 : messages.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      height: 160,
                      child: SingleChildScrollView(
                        child: _buildFaqQuickReplies(isRequestInProgress),
                      ),
                    ),
                  );
                }

                if (messages.isEmpty) {
                  return _buildEmptyState();
                }

                final message = messages[index - 1];
                final children = <Widget>[];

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
          _buildBottomInputArea(limitInfo, isRequestInProgress),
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
      actions: [
        IconButton(
          tooltip: 'New chat',
          icon: const Icon(
            Icons.add_comment_outlined,
            color: AppColors.primaryGreen,
          ),
          onPressed: ref.watch(chatRequestInProgressProvider)
              ? null
              : _startNewChat,
        ),
        const SizedBox(width: 8),
      ],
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
        sourceColor = const Color(0xFF4CAF50);
        break;
      case MessageSource.geminiAi:
        sourceLabel = ' ✨ Gemini AI';
        sourceColor = const Color(0xFF9C27B0);
        break;
      default:
        sourceLabel = '';
    }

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

  Widget _buildBottomInputArea(
    ChatLimitInfo? limitInfo,
    bool isRequestInProgress,
  ) {
    final isBlocked = _isBotAiBlockedNow(limitInfo);
    final isInteractionBlocked = isBlocked || isRequestInProgress;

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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'SiPeka bukan pengganti diagnosis dokter. Segera kunjungi\npuskesmas jika gejala memburuk.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 16),
          _buildChatLimitBanner(limitInfo),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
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
                            enabled: !isInteractionBlocked,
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
                          onTap: isInteractionBlocked
                              ? null
                              : _handleSendMessage,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isInteractionBlocked
                                  ? AppColors.grayForm
                                  : AppColors.primaryGreen,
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatLimitBanner(ChatLimitInfo? limitInfo) {
    final bool blocked = _isBotAiBlockedNow(limitInfo);
    final int remainingSeconds = _remainingResetSeconds(limitInfo);
    final Color accentColor = blocked
        ? const Color(0xFFD32F2F)
        : AppColors.primaryGreen;
    final Color backgroundColor = blocked
        ? const Color(0xFFFFEBEE)
        : const Color(0xFFE8F5E9);
    final String text = _buildLimitBannerText(
      limitInfo,
      blocked,
      remainingSeconds,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accentColor.withValues(alpha: 0.2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              blocked ? Icons.warning_rounded : Icons.info_outline,
              color: accentColor,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12,
                  color: accentColor,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqQuickReplies(bool isInteractionBlocked) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ..._orderedFaqSections.map((section) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.quiz_outlined,
                        size: 14,
                        color: AppColors.primaryGreen.withValues(alpha: 0.85),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        section.title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreen.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.primaryGreen.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
                        child: const Text(
                          'FAQ',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: section.questions
                        .map(
                          (question) => _buildFaqChip(
                            question,
                            isInteractionBlocked: isInteractionBlocked,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFaqChip(String question, {required bool isInteractionBlocked}) {
    return InkWell(
      onTap: isInteractionBlocked ? null : () => _sendQuickQuestion(question),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isInteractionBlocked
              ? const Color(0xFFE8F0E8)
              : const Color(0xFFF1FAF2),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppColors.primaryGreen.withValues(alpha: 0.28),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGreen.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 1),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.quiz_outlined,
                size: 12,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                question,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSendMessage([String? value]) async {
    if (ref.read(chatRequestInProgressProvider)) {
      return;
    }

    final message = _messageController.text.trim();
    if (message.isNotEmpty) {
      final sent = await ref
          .read(chatMessagesProvider.notifier)
          .sendMessage(message);
      if (sent) {
        _messageController.clear();
      }
    }
  }

  void _sendQuickQuestion(String question) {
    if (ref.read(chatRequestInProgressProvider)) {
      return;
    }

    _messageController.text = question;
    FocusScope.of(context).unfocus();
    _handleSendMessage();
  }

  void _startNewChat() {
    if (ref.read(chatRequestInProgressProvider)) {
      return;
    }

    ref.read(chatMessagesProvider.notifier).clearMessages();
    ref.read(chatMessagesProvider.notifier).addInitialGreeting();
    ref.read(chatLimitInfoProvider.notifier).clear();
    _messageController.clear();
    FocusScope.of(context).unfocus();

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _syncLimitCountdown(ChatLimitInfo? limitInfo) {
    final shouldTick = _isCountdownActive(limitInfo);

    if (shouldTick) {
      _limitCountdownTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});

        if (!_isCountdownActive(ref.read(chatLimitInfoProvider))) {
          _limitCountdownTimer?.cancel();
          _limitCountdownTimer = null;
        }
      });
      return;
    }

    _limitCountdownTimer?.cancel();
    _limitCountdownTimer = null;
  }

  bool _isCountdownActive(ChatLimitInfo? limitInfo) {
    if (limitInfo == null || !limitInfo.isBlocked) return false;
    final nextResetAt = limitInfo.nextResetAt;
    if (nextResetAt == null) return false;
    return DateTime.now().isBefore(nextResetAt);
  }

  bool _isBotAiBlockedNow(ChatLimitInfo? limitInfo) {
    if (limitInfo == null) return false;
    if (!limitInfo.isBlocked) return false;
    final nextResetAt = limitInfo.nextResetAt;
    if (nextResetAt == null) return true;
    return DateTime.now().isBefore(nextResetAt);
  }

  int _remainingResetSeconds(ChatLimitInfo? limitInfo) {
    final nextResetAt = limitInfo?.nextResetAt;
    if (nextResetAt == null) return 0;
    final seconds = nextResetAt.difference(DateTime.now()).inSeconds;
    return seconds > 0 ? seconds : 0;
  }

  String _formatCountdown(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final minuteText = minutes.toString().padLeft(2, '0');
    final secondText = seconds.toString().padLeft(2, '0');
    return '$minuteText:$secondText';
  }

  String _buildLimitBannerText(
    ChatLimitInfo? limitInfo,
    bool blocked,
    int remainingSeconds,
  ) {
    if (limitInfo == null) {
      return 'Limit bot AI: ${ChatLimitInfo.minuteLimit} request/menit • ${ChatLimitInfo.dailyLimit} request/hari. FAQ tetap bebas.';
    }

    if (!blocked) {
      if (limitInfo.allowed) {
        return 'Bot AI siap dipakai lagi. FAQ tetap bebas.';
      }
      return '1 menit sudah terlewat, kamu bisa request ke bot AI lagi. FAQ tetap bebas.';
    }

    if (remainingSeconds > 0) {
      return 'Tunggu ${_formatCountdown(remainingSeconds)} lagi, lalu kamu bisa request ke bot AI kembali. FAQ tetap bebas.';
    }

    return '1 menit sudah terlewat, kamu bisa request ke bot AI lagi. FAQ tetap bebas.';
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
