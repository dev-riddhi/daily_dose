import 'dart:math';

import '../models/news_article.dart';

class NewsService {
  NewsService({Random? random}) : _random = random ?? Random();

  final Random _random;

  static const List<String> _categories = [
    'World',
    'Tech',
    'Business',
    'Science',
    'Health',
    'Sports',
    'Culture',
    'Travel',
  ];

  static const List<String> _sources = [
    'Daily Pulse',
    'The Brief',
    'City Desk',
    'Wire Today',
    'Open Journal',
    'Signal News',
  ];

  static const List<String> _imagePool = [
    'https://images.unsplash.com/photo-1451188502541-13943edb6acb?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1526304640581-d334cdbbf45e?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1520975899852-6f23f1f7a6bf?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1519682577862-22b62b24e493?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1446776811953-b23d57bd21aa?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1520975682038-27d340dbed79?auto=format&fit=crop&w=1600&q=80',
  ];

  Future<List<NewsArticle>> fetchNews({
    int page = 0,
    int pageSize = 10,
    Duration delay = const Duration(milliseconds: 900),
  }) async {
    await Future<void>.delayed(delay);

    final now = DateTime.now();
    final start = page * pageSize;

    return List.generate(pageSize, (i) {
      final index = start + i;
      final category = _categories[index % _categories.length];
      final source = _sources[index % _sources.length];
      final publishedAt = now.subtract(Duration(hours: 3 * index + 2));
      final heroImage = _imagePool[index % _imagePool.length];

      final title = _titleFor(category: category, index: index);
      final summary = _summaryFor(category: category, index: index);
      final content = _contentFor(category: category, index: index);

      return NewsArticle(
        id: 'article_$index',
        title: title,
        summary: summary,
        imageUrl: heroImage,
        source: source,
        category: category,
        publishedAt: publishedAt,
        content: content,
      );
    });
  }

  String _titleFor({required String category, required int index}) {
    final patterns = <String>[
      'Inside $category: The quiet shift reshaping tomorrow',
      '$category update: What changed overnight—and why it matters',
      'A closer look at $category: Signals you can’t ignore',
      '$category in focus: The story behind the headline',
      'How $category is evolving faster than we expected',
    ];
    return patterns[(index + _random.nextInt(patterns.length)) % patterns.length];
  }

  String _summaryFor({required String category, required int index}) {
    final snippets = <String>[
      'A short, AI-style brief that highlights the key takeaway, the stakes, and what to watch next.',
      'A fast read: the main development, who it impacts, and the most likely next step.',
      'The essential context in two minutes—plus the surprising detail everyone’s missing.',
      'A clean summary of the latest move and the ripple effects across the week ahead.',
    ];
    final base = snippets[(index + _random.nextInt(snippets.length)) % snippets.length];
    return '$base In $category, momentum is building around a handful of subtle but important signals.';
  }

  String _contentFor({required String category, required int index}) {
    final paragraphs = <String>[
      'This is the full, scrollable content for the article. It’s written like a narrative: clear, calm, and designed to be read on a phone.',
      'Analysts point to a mix of practical constraints and shifting preferences. Together, they’re changing how decisions get made in real time.',
      'What’s different now is the speed. Smaller updates compound quickly—turning what used to be a quarterly trend into a weekly one.',
      'For readers, the takeaway is straightforward: watch the incentives, track the second-order effects, and expect more iteration than certainty.',
      'If this momentum holds, the next chapter won’t be a single announcement—it’ll be a series of small moves that add up to a new normal.',
    ];
    final lead = 'Today in $category, a set of developments is drawing attention across the industry.';
    final body = paragraphs.join('\n\n');
    return '$lead\n\n$body\n\n(Story ID: article_$index)';
  }
}

