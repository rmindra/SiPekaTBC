class ChatLimitInfo {
  static const int minuteLimit = 1;
  static const int dailyLimit = 5;

  final bool allowed;
  final String message;
  final String? limitScope;
  final int remainingMinute;
  final int remainingDaily;
  final int retryAfterSeconds;
  final DateTime? nextResetAt;

  const ChatLimitInfo({
    required this.allowed,
    required this.message,
    required this.remainingMinute,
    required this.remainingDaily,
    required this.retryAfterSeconds,
    this.limitScope,
    this.nextResetAt,
  });

  bool get isBlocked => !allowed;

  factory ChatLimitInfo.blocked({
    required String message,
    String? limitScope,
    int remainingMinute = 0,
    int remainingDaily = 0,
    int retryAfterSeconds = 0,
    DateTime? nextResetAt,
  }) {
    return ChatLimitInfo(
      allowed: false,
      message: message,
      limitScope: limitScope,
      remainingMinute: remainingMinute,
      remainingDaily: remainingDaily,
      retryAfterSeconds: retryAfterSeconds,
      nextResetAt: nextResetAt,
    );
  }

  factory ChatLimitInfo.fromRpc(dynamic response) {
    Map<String, dynamic>? row;

    if (response is Map) {
      row = Map<String, dynamic>.from(response);
    } else if (response is List && response.isNotEmpty) {
      final first = response.first;
      if (first is Map) {
        row = Map<String, dynamic>.from(first);
      }
    }

    if (row == null) {
      return ChatLimitInfo.blocked(
        message: 'Gagal mengecek limit chat. Silakan coba lagi.',
      );
    }

    return ChatLimitInfo(
      allowed: _toBool(row['allowed']),
      message: (row['message'] ?? '').toString(),
      limitScope: row['limit_scope']?.toString(),
      remainingMinute: _toInt(row['remaining_minute']),
      remainingDaily: _toInt(row['remaining_daily']),
      retryAfterSeconds: _toInt(row['retry_after_seconds']),
      nextResetAt: _toDateTime(row['next_reset_at']),
    );
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value.toLowerCase() == 'true';
    return false;
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
