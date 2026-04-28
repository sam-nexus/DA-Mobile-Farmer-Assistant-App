import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../services/community_service.dart';
import 'create_post_screen.dart';
import 'package:farmer_assistant/providers/language_provider.dart';

class MyPostsScreen extends StatefulWidget {
  const MyPostsScreen({super.key});

  @override
  State<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends State<MyPostsScreen> {
  final CommunityService _service = CommunityService();
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();
  String? _error;
  bool _isOfflineMode = false;

  static const String _cacheKey = 'my_posts_cache';
  static const String _cacheTimestampKey = 'my_posts_timestamp';
  static const Duration _cacheDuration = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _loadFromCache();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(_cacheKey);
    final timestamp = prefs.getInt(_cacheTimestampKey);
    final now = DateTime.now().millisecondsSinceEpoch;

    if (cachedData != null &&
        timestamp != null &&
        (now - timestamp) < _cacheDuration.inMilliseconds) {
      try {
        final List<dynamic> decoded = json.decode(cachedData);
        setState(() {
          _posts = decoded.cast<Map<String, dynamic>>();
          _isLoading = false;
          _hasMore = true;
          _isOfflineMode = false;
        });
      } catch (e) {
        await _fetchPosts(refresh: true);
      }
    } else {
      await _fetchPosts(refresh: true);
    }
  }

  Future<void> _fetchPosts({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
      setState(() {
        _isLoading = true;
        _error = null;
        _isOfflineMode = false;
      });
    }
    if (!_hasMore && !refresh) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    final farmerId = authProvider.currentUser?.id;
    if (token == null || farmerId == null) {
      setState(() {
        _isLoading = false;
        _error = 'not_authenticated';
      });
      return;
    }

    try {
      final data = await _service.getMyPosts(token, int.parse(farmerId), page: _currentPage, limit: 10);
      final List<Map<String, dynamic>> newPosts = List.from(data['data']);
      setState(() {
        if (refresh) {
          _posts = newPosts;
        } else {
          _posts.addAll(newPosts);
        }
        _isLoading = false;
        _isRefreshing = false;
        _isLoadingMore = false;
        _hasMore = newPosts.length == 10;
        _error = null;
        _isOfflineMode = false;
      });
      if (refresh && _currentPage == 1) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, json.encode(_posts));
        await prefs.setInt(_cacheTimestampKey, DateTime.now().millisecondsSinceEpoch);
      }
    } catch (e) {
      if (_posts.isEmpty) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
          _isLoadingMore = false;
          _error = 'unable_to_load_posts';
          _isOfflineMode = true;
        });
      } else {
        setState(() {
          _isRefreshing = false;
          _isLoadingMore = false;
          _isOfflineMode = true;
        });
        if (mounted) {
          final lang = Provider.of<LanguageProvider>(context, listen: false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(lang.getLocalizedString('using_cached_posts')),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore &&
        !_isOfflineMode) {
      _isLoadingMore = true;
      _currentPage++;
      _fetchPosts(refresh: false);
    }
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await _fetchPosts(refresh: true);
  }

  Future<void> _onDeletePost(int postId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.getLocalizedString('delete_post')),
        content: Text(lang.getLocalizedString('delete_post_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(lang.getLocalizedString('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              lang.getLocalizedString('delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _service.deletePost(token, postId);
      setState(() {
        _posts.removeWhere((p) => p['post_id'] == postId);
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, json.encode(_posts));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.getLocalizedString('post_deleted'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${lang.getLocalizedString('error')}: $e')),
        );
      }
    }
  }

  Future<void> _onEditPost(Map<String, dynamic> post) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostScreen(existingPost: post),
      ),
    );
    if (result == true) {
      await _refresh();
    }
  }

  String _formatDate(String dateStr, LanguageProvider lang) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inDays > 7) return DateFormat('MMM d, yyyy').format(date);
      if (diff.inDays > 1) return '${diff.inDays} ${lang.getLocalizedString('days_ago')}';
      if (diff.inDays == 1) return lang.getLocalizedString('yesterday');
      if (diff.inHours > 0) return '${diff.inHours} ${lang.getLocalizedString('hours_ago')}';
      if (diff.inMinutes > 0) return '${diff.inMinutes} ${lang.getLocalizedString('minutes_ago')}';
      return lang.getLocalizedString('just_now');
    } catch (e) {
      return dateStr;
    }
  }

  void _showPostOptions(Map<String, dynamic> post) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: Text(lang.getLocalizedString('edit_post')),
              onTap: () {
                Navigator.pop(context);
                _onEditPost(post);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: Text(
                lang.getLocalizedString('delete_post'),
                style: const TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _onDeletePost(post['post_id']);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final lang = Provider.of<LanguageProvider>(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
        appBar: AppBar(
          title: Text(lang.getLocalizedString('my_posts'), style: const TextStyle(fontWeight: FontWeight.w600)),
          centerTitle: false,
          elevation: 0,
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: isDarkMode ? Colors.white : Colors.black87),
            onPressed: () => Navigator.pop(context),
          ),
          foregroundColor: isDarkMode ? Colors.white : Colors.black87,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
      appBar: AppBar(
        title: Text(lang.getLocalizedString('my_posts'), style: const TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDarkMode ? Colors.white : Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        foregroundColor: isDarkMode ? Colors.white : Colors.black87,
      ),
      body: Column(
        children: [
          if (_isOfflineMode && _posts.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              color: Colors.orange.withOpacity(0.9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    lang.getLocalizedString('offline_mode_cached_posts'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: _error != null && _posts.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.wifi_off,
                              size: 60,
                              color: isDarkMode ? Colors.white70 : Colors.grey[600],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              lang.getLocalizedString(_error!),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDarkMode ? Colors.white70 : Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _refresh,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(lang.getLocalizedString('retry')),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _posts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.article_outlined,
                                size: 80,
                                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                lang.getLocalizedString('no_posts_yet'),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: isDarkMode ? Colors.white70 : Colors.grey[700],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                lang.getLocalizedString('create_first_post_hint'),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDarkMode ? Colors.grey.shade500 : Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          itemCount: _posts.length + (_isLoadingMore && !_isOfflineMode ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == _posts.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }
                            final post = _posts[index];
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                color: isDarkMode ? Colors.grey.shade800 : Colors.white,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onLongPress: () => _showPostOptions(post),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                _formatDate(post['created_at'], lang),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500,
                                                ),
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              onSelected: (value) {
                                                if (value == 'edit') _onEditPost(post);
                                                if (value == 'delete') _onDeletePost(post['post_id']);
                                              },
                                              itemBuilder: (context) => [
                                                PopupMenuItem(
                                                  value: 'edit',
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.edit, size: 18),
                                                      const SizedBox(width: 8),
                                                      Text(lang.getLocalizedString('edit')),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuItem(
                                                  value: 'delete',
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.delete, size: 18, color: Colors.red),
                                                      const SizedBox(width: 8),
                                                      Text(lang.getLocalizedString('delete')),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        if (post['description'] != null && post['description'].isNotEmpty)
                                          Text(
                                            post['description'],
                                            style: TextStyle(
                                              fontSize: 15,
                                              height: 1.3,
                                              color: isDarkMode ? Colors.white70 : Colors.black87,
                                            ),
                                          ),
                                        const SizedBox(height: 8),
                                        if (post['image_path'] != null && post['image_path'].isNotEmpty)
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(12),
                                            child: Image.network(
                                              post['image_path'],
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              height: 450,
                                              cacheWidth: 800,
                                              loadingBuilder: (context, child, loadingProgress) {
                                                if (loadingProgress == null) return child;
                                                return Container(
                                                  height: 450,
                                                  color: Colors.grey.shade300,
                                                  child: const Center(child: CircularProgressIndicator()),
                                                );
                                              },
                                              errorBuilder: (_, __, ___) => Container(
                                                height: 450,
                                                color: Colors.grey.shade300,
                                                child: const Center(child: Icon(Icons.broken_image, size: 50)),
                                              ),
                                            ),
                                          ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.favorite_border,
                                              size: 18,
                                              color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${post['like_count'] ?? 0}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500,
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            Icon(
                                              Icons.comment_outlined,
                                              size: 18,
                                              color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${post['comment_count'] ?? 0}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}