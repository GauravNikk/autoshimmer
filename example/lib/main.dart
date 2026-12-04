import 'package:flutter/material.dart';
import 'package:shimmer_ui/shimmer_ui.dart';

void main() {
  runApp(const AutoShimmerExampleApp());
}

class AutoShimmerExampleApp extends StatefulWidget {
  const AutoShimmerExampleApp({super.key});

  @override
  State<AutoShimmerExampleApp> createState() => _AutoShimmerExampleAppState();
}

class _AutoShimmerExampleAppState extends State<AutoShimmerExampleApp> {
  bool _isLoading = true;
  bool _isDark = false;

  static const List<_Article> _articles = <_Article>[
    _Article(
      author: 'Ada Lovelace',
      title: 'Notes on the Analytical Engine',
      subtitle: 'Early foundations of algorithmic computation.',
      tag: 'History',
    ),
    _Article(
      author: 'Alan Turing',
      title: 'Computing Machinery and Intelligence',
      subtitle: 'Exploring machine reasoning and symbolic computation.',
      tag: 'Theory',
    ),
    _Article(
      author: 'Grace Hopper',
      title: 'Compilers and Readable Code',
      subtitle: 'Bridging human language and machine instructions.',
      tag: 'Systems',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'autoshimmer Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: _isDark ? Brightness.dark : Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('autoshimmer Example'),
          actions: <Widget>[
            IconButton(
              tooltip: 'Toggle theme',
              icon: Icon(_isDark ? Icons.light_mode : Icons.dark_mode),
              onPressed: () => setState(() => _isDark = !_isDark),
            ),
            IconButton(
              tooltip: _isLoading ? 'Show loaded data' : 'Show shimmer',
              icon: Icon(_isLoading ? Icons.visibility : Icons.hourglass_top),
              onPressed: () => setState(() => _isLoading = !_isLoading),
            ),
          ],
        ),
        body: AutoShimmerList(
          isLoading: _isLoading,
          skeletonCount: 6,
          itemCount: _articles.length,
          padding: const EdgeInsets.all(16),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          placeholderItemBuilder: (_, _) => const _ArticleCard(
            article: _Article(
              author: 'Placeholder Author',
              title: 'Sample article headline of medium length',
              subtitle: 'Two-line sample summary describing the loaded item.',
              tag: 'Topic',
            ),
          ),
          itemBuilder: (_, int index) =>
              _ArticleCard(article: _articles[index]),
        ),
      ),
    );
  }
}

class _Article {
  const _Article({
    required this.author,
    required this.title,
    required this.subtitle,
    required this.tag,
  });

  final String author;
  final String title;
  final String subtitle;
  final String tag;
}

class _ArticleCard extends StatelessWidget {
  const _ArticleCard({required this.article});

  final _Article article;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(
              radius: 24,
              child: Text(article.author.substring(0, 1)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    article.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    article.subtitle,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${article.author} · ${article.tag}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
