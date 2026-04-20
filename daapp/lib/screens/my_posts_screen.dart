import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../services/community_service.dart';
import 'create_post_screen.dart';

class MyPostsScreen extends StatefulWidget {
  const MyPostsScreen({super.key});

  @override
  State<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends State<MyPostsScreen> {
  final CommunityService _service = CommunityService();
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadPosts({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
      setState(() {
        _posts = [];
        _isLoading = true;
        _error = null;
      });
    }
    if (!_hasMore && !refresh) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    final farmerId = authProvider.currentUser?.id;
    if (token == null || farmerId == null) return;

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
        _isLoadingMore = false;
        _hasMore = newPosts.length == 10;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _error = e.toString();
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _isLoadingMore = true;
      _currentPage++;
      _loadPosts(refresh: false);
    }
  }

  Future<void> _refresh() async {
    await _loadPosts(refresh: true);
  }

  Future<void> _onDeletePost(int postId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _service.deletePost(token, postId);
      setState(() {
        _posts.removeWhere((p) => p['post_id'] == postId);
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post deleted')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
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

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inDays > 7) return DateFormat('MMM d, yyyy').format(date);
      if (diff.inDays > 1) return '${diff.inDays} days ago';
      if (diff.inDays == 1) return 'Yesterday';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'My Posts',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDarkMode ? Colors.white : Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        foregroundColor: isDarkMode ? Colors.white : Colors.black87,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          const Icon(Icons.error_outline, size: 60, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(_error!),
                          const SizedBox(height: 16),
                          ElevatedButton(onPressed: _refresh, child: const Text('Retry')),
                        ],
                      ),
                    ),
                  )
                : _posts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.article_outlined, size: 80, color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            Text(
                              'No posts yet',
                              style: TextStyle(fontSize: 18, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Create your first post from the Community tab',
                              style: TextStyle(fontSize: 14, color: isDarkMode ? Colors.grey.shade500 : Colors.grey.shade500),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        itemCount: _posts.length + (_isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _posts.length) {
                            return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
                          }
                          final post = _posts[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 2,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            color: isDarkMode ? Colors.grey.shade800 : Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header with date and actions
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _formatDate(post['created_at']),
                                          style: TextStyle(fontSize: 12, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'edit') _onEditPost(post);
                                          if (value == 'delete') _onDeletePost(post['post_id']);
                                        },
                                        itemBuilder: (context) => [
                                          const PopupMenuItem(value: 'edit', child: Row(
                                            children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')],
                                          )),
                                          const PopupMenuItem(value: 'delete', child: Row(
                                            children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete')],
                                          )),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  // Description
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
                                  // Image
                                  if (post['image_path'] != null && post['image_path'].isNotEmpty)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        post['image_path'],
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: 450,
                                        errorBuilder: (_, __, ___) => Container(
                                          height: 450,
                                          color: Colors.grey.shade300,
                                          child: const Center(child: Icon(Icons.broken_image, size: 50)),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 8),
                                  // Stats row (likes and comments)
                                  Row(
                                    children: [
                                      Icon(Icons.favorite_border, size: 18, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${post['like_count'] ?? 0}',
                                        style: TextStyle(fontSize: 12, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500),
                                      ),
                                      const SizedBox(width: 16),
                                      Icon(Icons.comment_outlined, size: 18, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${post['comment_count'] ?? 0}',
                                        style: TextStyle(fontSize: 12, color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}