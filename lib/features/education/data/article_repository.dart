import 'package:sipekatbc/service/supabase_client.dart';

import 'models/article_model.dart';

class ReadingHistoryItem {
  final Article article;
  final DateTime lastReadAt;

  const ReadingHistoryItem({required this.article, required this.lastReadAt});
}

class ArticleRepository {
  final _client = supabase;

  Future<List<Article>> fetchArticles({int? limit, int? offset}) async {
    final query = _client
        .from('articles')
        .select()
        .order('created_at', ascending: false);

    final res = limit == null
        ? await query
        : await query.range(offset ?? 0, (offset ?? 0) + limit - 1);

    return (res as List)
        .map((row) => Article.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<Article> fetchArticleById(String articleId) async {
    final res = await _client
        .from('articles')
        .select()
        .eq('id', articleId)
        .single();

    return Article.fromJson(res);
  }

  Future<Article> createArticle({
    required String title,
    required String content,
    required String category,
    String? coverUrl,
    String? sourceUrl,
  }) async {
    final user = _client.auth.currentUser;
    final payload = <String, dynamic>{
      'title': title,
      'content': content,
      'category': category,
      'cover_url': coverUrl,
      'source_url': sourceUrl,
      'author_id': user?.id,
    };

    final res = await _client
        .from('articles')
        .insert(payload)
        .select()
        .single();

    return Article.fromJson(res);
  }

  Future<Map<String, int>> fetchReadingProgressMap() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      return {};
    }

    final res = await _client
        .from('reading_history')
        .select('article_id, progress')
        .eq('user_id', user.id);

    final map = <String, int>{};

    for (final row in res as List) {
      final data = row as Map<String, dynamic>;
      final articleId = data['article_id'] as String?;
      final progress = data['progress'] as int?;

      if (articleId != null) {
        map[articleId] = progress ?? 0;
      }
    }

    return map;
  }

  Future<void> markRead(String articleId) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      return;
    }

    await _client.from('reading_history').upsert({
      'user_id': user.id,
      'article_id': articleId,
      'progress': 1,
      'last_read_at': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id,article_id');
  }

  Future<int> fetchWeeklyReadCount() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      return 0;
    }

    final now = DateTime.now();
    final startOfWeek = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));

    final res = await _client
        .from('reading_history')
        .select('article_id')
        .eq('user_id', user.id)
        .eq('progress', 1)
        .gte('last_read_at', startOfWeek.toIso8601String());

    return (res as List).length;
  }

  Future<bool> isBookmarked(String articleId) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      return false;
    }

    final res = await _client
        .from('article_bookmarks')
        .select('article_id')
        .eq('user_id', user.id)
        .eq('article_id', articleId);

    return (res as List).isNotEmpty;
  }

  Future<List<ReadingHistoryItem>> fetchReadingHistory() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      return [];
    }

    final rows = await _client
        .from('reading_history')
        .select('article_id, last_read_at, progress')
        .eq('user_id', user.id)
        .eq('progress', 1)
        .order('last_read_at', ascending: false);

    final historyRows = rows as List;
    final result = <ReadingHistoryItem>[];

    for (final row in historyRows) {
      final data = row as Map<String, dynamic>;
      final articleId = data['article_id'] as String?;
      final lastReadAtRaw = data['last_read_at'] as String?;

      if (articleId == null || lastReadAtRaw == null) {
        continue;
      }

      try {
        final article = await fetchArticleById(articleId);
        result.add(
          ReadingHistoryItem(
            article: article,
            lastReadAt: DateTime.parse(lastReadAtRaw),
          ),
        );
      } catch (_) {
        continue;
      }
    }

    return result;
  }

  Future<bool> toggleBookmark(String articleId) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('User tidak ditemukan');
    }

    final bookmarked = await isBookmarked(articleId);

    if (bookmarked) {
      await _client
          .from('article_bookmarks')
          .delete()
          .eq('user_id', user.id)
          .eq('article_id', articleId);

      return false;
    }

    await _client.from('article_bookmarks').insert({
      'user_id': user.id,
      'article_id': articleId,
      'created_at': DateTime.now().toIso8601String(),
    });

    return true;
  }

  Future<List<Article>> fetchBookmarkedArticles() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      return [];
    }

    final bookmarkRows = await _client
        .from('article_bookmarks')
        .select('article_id, created_at')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    final articleIds = <String>[];

    for (final row in bookmarkRows as List) {
      final data = row as Map<String, dynamic>;
      final articleId = data['article_id'] as String?;

      if (articleId != null) {
        articleIds.add(articleId);
      }
    }

    if (articleIds.isEmpty) {
      return [];
    }

    final articles = await Future.wait(
      articleIds.map((articleId) => fetchArticleById(articleId)),
    );

    return articles;
  }

  Future<void> deleteArticle(String articleId) async {
    await supabase.from('articles').delete().eq('id', articleId);
  }
}
