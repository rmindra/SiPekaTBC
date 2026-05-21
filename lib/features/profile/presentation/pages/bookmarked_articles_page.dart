import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sipekatbc/core/constants/app_colors.dart';
import 'package:sipekatbc/features/education/data/article_repository.dart';
import 'package:sipekatbc/features/education/data/models/article_model.dart';
import 'package:sipekatbc/features/education/presentation/widgets/education_article_card.dart';

class BookmarkedArticlesPage extends StatefulWidget {
  const BookmarkedArticlesPage({super.key});

  @override
  State<BookmarkedArticlesPage> createState() => _BookmarkedArticlesPageState();
}

class _BookmarkedArticlesPageState extends State<BookmarkedArticlesPage> {
  final ArticleRepository _repository = ArticleRepository();
  late Future<List<Article>> _bookmarkedArticlesFuture;

  @override
  void initState() {
    super.initState();
    _bookmarkedArticlesFuture = _repository.fetchBookmarkedArticles();
  }

  Future<void> _refresh() async {
    setState(() {
      _bookmarkedArticlesFuture = _repository.fetchBookmarkedArticles();
    });
    await _bookmarkedArticlesFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primaryGreen),
          onPressed: () => context.pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Bookmark Artikel',
          style: TextStyle(
            color: AppColors.primaryGreen,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: FutureBuilder<List<Article>>(
        future: _bookmarkedArticlesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Gagal memuat bookmark'));
          }

          final articles = snapshot.data ?? [];

          if (articles.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: const [
                  SizedBox(height: 80),
                  Icon(Icons.bookmark_outline, size: 64, color: AppColors.grayIcon),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Belum ada artikel yang disimpan',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: articles.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final article = articles[index];
                final coverUrl = article.coverUrl ?? '';

                return InkWell(
                  onTap: () async {
                    await context.push('/article-detail/${article.id}');
                    await _refresh();
                  },
                  child: EducationArticleCard(
                    category: article.category.toUpperCase(),
                    title: article.title,
                    isRead: false,
                    imageUrl: coverUrl,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}