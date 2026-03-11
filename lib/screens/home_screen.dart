import 'dart:async';

import 'package:flutter/material.dart';

import '../models/news_article.dart';
import '../services/preferences_service.dart';
import '../services/news_service.dart';
import '../widgets/news_card.dart';
import 'article_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.preferredCategories});

  final List<String>? preferredCategories;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = NewsService();
  final _pageController = PageController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _prefs = PreferencesService();

  final List<NewsArticle> _articles = [];
  final Set<String> _bookmarks = {};

  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 0;

  String _query = '';
  String _category = 'All';
  bool _showBookmarksOnly = false;
  Timer? _debounce;

  static const _pageSize = 10;
  static const List<String> _categories = [
    'All',
    'World',
    'Tech',
    'Business',
    'Science',
    'Health',
    'Sports',
    'Culture',
    'Travel',
  ];

  List<String> get _categoryOptions {
    final preferred = widget.preferredCategories;
    if (preferred == null || preferred.isEmpty) return _categories;
    return <String>['All', ...preferred];
  }

  @override
  void initState() {
    super.initState();
    final preferred = widget.preferredCategories;
    if (preferred != null && preferred.isNotEmpty) {
      _category = preferred.first;
    }
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _hasMore = true;
      _page = 0;
      _articles.clear();
    });

    try {
      final first = await _service.fetchNews(page: 0, pageSize: _pageSize);
      if (!mounted) return;
      setState(() {
        _articles.addAll(first);
        _loading = false;
        _hasMore = first.length == _pageSize;
        _page = 1;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('Couldn’t refresh news. Try again.');
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading || !_hasMore) return;
    setState(() => _loadingMore = true);

    try {
      final next = await _service.fetchNews(page: _page, pageSize: _pageSize);
      if (!mounted) return;
      setState(() {
        _articles.addAll(next);
        _loadingMore = false;
        _hasMore = next.length == _pageSize;
        _page += 1;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      _snack('Couldn’t load more. Pull to refresh.');
    }
  }

  void _snack(String msg) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(msg)));
  }

  void _toggleBookmark(NewsArticle a) {
    setState(() {
      if (_bookmarks.contains(a.id)) {
        _bookmarks.remove(a.id);
      } else {
        _bookmarks.add(a.id);
      }
    });
  }

  Future<void> _openFilters() async {
    _searchController.text = _query;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final viewInsets = MediaQuery.viewInsetsOf(context);
        return Padding(
          padding: EdgeInsets.only(bottom: viewInsets.bottom),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    'Search & Filters',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _SearchBar(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: _setQuery,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categoryOptions.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 10),
                      itemBuilder: (context, i) {
                        final c = _categoryOptions[i];
                        final selected = _category == c;
                        return ChoiceChip(
                          selected: selected,
                          label: Text(c),
                          onSelected: (_) => setState(() => _category = c),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonal(
                          onPressed: () {
                            setState(() {
                              _query = '';
                              _searchController.clear();
                              _category = 'All';
                              _showBookmarksOnly = false;
                            });
                            Navigator.of(context).pop();
                          },
                          child: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () async {
                      await _prefs.clearPreferredCategories();
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      _snack('Onboarding reset. Restart the app to re-pick categories.');
                    },
                    child: const Text('Reset onboarding'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openArticle(NewsArticle a) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArticleScreen(
          article: a,
          isBookmarked: _bookmarks.contains(a.id),
          onToggleBookmark: () => _toggleBookmark(a),
        ),
      ),
    );
  }

  void _setQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  List<NewsArticle> get _filtered {
    Iterable<NewsArticle> items = _articles;

    if (_category != 'All') {
      items = items.where((a) => a.category == _category);
    }
    if (_showBookmarksOnly) {
      items = items.where((a) => _bookmarks.contains(a.id));
    }
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      items = items.where(
        (a) =>
            a.title.toLowerCase().contains(q) ||
            a.summary.toLowerCase().contains(q) ||
            a.source.toLowerCase().contains(q) ||
            a.category.toLowerCase().contains(q),
      );
    }

    return items.toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtered = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Daily News',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: cs.onSurface,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _openFilters,
            icon: const Icon(Icons.settings),
            tooltip: 'Search & filters',
          ),
          IconButton(
            onPressed: () =>
                setState(() => _showBookmarksOnly = !_showBookmarksOnly),
            icon: Icon(
              _showBookmarksOnly ? Icons.bookmarks : Icons.bookmarks_outlined,
            ),
            tooltip: _showBookmarksOnly
                ? 'Showing bookmarks'
                : 'Show bookmarks',
          ),
          const SizedBox(width: 6),
        ],
      ),

      // bottomNavigationBar: CrystalNavigationBar(
      //   currentIndex: _navIndex,
      //   backgroundColor: Colors.black.withValues(alpha: 0.1),
      //   unselectedItemColor: const Color.fromARGB(179, 214, 107, 107),
      //   selectedItemColor: Colors.red,
      //   borderWidth: 2,
      //   outlineBorderColor: Colors.white.withValues(alpha: 0.1),
      //   onTap: _handleIndexChanged,
      //   items: [
      //     /// Home
      //     CrystalNavigationBarItem(
      //       icon: Icons.home,
      //       unselectedIcon: Icons.home,

      //       badge: Badge(
      //         label: Text("9+", style: TextStyle(color: Colors.white)),
      //       ),
      //     ),

      //     /// Favourite
      //     CrystalNavigationBarItem(
      //       icon: Icons.heart_broken,
      //       unselectedIcon: Icons.heart_broken,
      //     ),

      //     /// Add
      //     CrystalNavigationBarItem(icon: Icons.add, unselectedIcon: Icons.add),

      //     /// Search
      //     CrystalNavigationBarItem(
      //       icon: Icons.search,
      //       unselectedIcon: Icons.search,
      //     ),

      //     /// Profile
      //     CrystalNavigationBarItem(
      //       icon: Icons.person,
      //       unselectedIcon: Icons.person,
      //     ),
      //   ],
      // ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: Builder(
          builder: (context) {
            if (_loading && _articles.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.6,
                    child: Center(
                      child: CircularProgressIndicator(color: cs.primary),
                    ),
                  ),
                ],
              );
            }

            if (filtered.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.6,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No stories match your filters.\nTap the filter icon to adjust.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: filtered.length + (_hasMore ? 1 : 0),
              onPageChanged: (index) {
                if (_hasMore && index >= filtered.length - 2) {
                  unawaited(_loadMore());
                }
              },
              itemBuilder: (context, index) {
                if (index >= filtered.length) {
                  return Center(
                    child: _loadingMore
                        ? CircularProgressIndicator(color: cs.primary)
                        : Text(
                            'Pull to refresh',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                  );
                }

                final a = filtered[index];
                return SafeArea(
                  top: false,
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: NewsCard(
                      article: a,
                      isBookmarked: _bookmarks.contains(a.id),
                      onTap: () => _openArticle(a),
                      onToggleBookmark: () => _toggleBookmark(a),
                      height: MediaQuery.sizeOf(context).height * 0.78,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.onChanged,
    required this.focusNode,
    required this.controller,
  });

  final ValueChanged<String> onChanged;
  final FocusNode focusNode;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
      child: TextField(
        focusNode: focusNode,
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search stories, sources, categories…',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: cs.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: cs.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: cs.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: cs.primary, width: 1.2),
          ),
        ),
      ),
    );
  }
}
