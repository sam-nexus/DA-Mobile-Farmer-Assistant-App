import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../services/community_service.dart';
import 'create_post_screen.dart';
import 'comments_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final CommunityService _service = CommunityService();
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();
  String? _error;

  // Cache keys
  static const String _cacheKey = 'community_posts_cache';
  static const String _cacheTimestampKey = 'community_posts_timestamp';
  static const Duration _cacheDuration = Duration(minutes: 5);
  static const String _likedPostsKey = 'liked_posts'; // store liked post IDs

  Set<int> _likedPostIds = {};

  @override
  void initState() {
    super.initState();
    _loadLikedPosts();
    _loadFromCache();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadLikedPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final likedJson = prefs.getString(_likedPostsKey);
    if (likedJson != null) {
      try {
        final List<dynamic> list = json.decode(likedJson);
        _likedPostIds = list.map((e) => e as int).toSet();
      } catch (e) {
        _likedPostIds = {};
      }
    }
  }

  Future<void> _saveLikedPosts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_likedPostsKey, json.encode(_likedPostIds.toList()));
  }

  void _applyLikedStatusToPosts() {
    for (int i = 0; i < _posts.length; i++) {
      final postId = _posts[i]['post_id'] as int;
      _posts[i]['is_liked'] = _likedPostIds.contains(postId);
    }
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
          _applyLikedStatusToPosts(); // apply local liked status
          _isLoading = false;
          _hasMore = true;
        });
      } catch (e) {
        await _fetchFreshData(refresh: true);
      }
    } else {
      await _fetchFreshData(refresh: true);
    }
  }

  Future<void> _fetchFreshData({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    if (!_hasMore && !refresh) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      final data = await _service.getFeed(token, page: _currentPage, limit: 10);
      final List<Map<String, dynamic>> newPosts = List.from(data['data']);
      setState(() {
        if (refresh) {
          _posts = newPosts;
        } else {
          _posts.addAll(newPosts);
        }
        _applyLikedStatusToPosts(); // ensure liked status from local storage
        _isLoading = false;
        _isRefreshing = false;
        _isLoadingMore = false;
        _hasMore = newPosts.length == 10;
      });

      // Cache first page only
      if (refresh && _currentPage == 1) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, json.encode(_posts));
        await prefs.setInt(
          _cacheTimestampKey,
          DateTime.now().millisecondsSinceEpoch,
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
        _isLoadingMore = false;
        _error = e.toString();
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _isLoadingMore = true;
      _currentPage++;
      _fetchFreshData(refresh: false);
    }
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await _fetchFreshData(refresh: true);
  }

  Future<void> _onLikeToggled(int postId, bool currentLiked) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    final postIndex = _posts.indexWhere((p) => p['post_id'] == postId);
    if (postIndex == -1) return;

    final oldLiked = _posts[postIndex]['is_liked'] ?? false;
    final oldCount = _posts[postIndex]['like_count'] as int;

    // Optimistic update
    setState(() {
      if (oldLiked) {
        _likedPostIds.remove(postId);
        _posts[postIndex]['like_count'] = oldCount - 1;
      } else {
        _likedPostIds.add(postId);
        _posts[postIndex]['like_count'] = oldCount + 1;
      }
      _posts[postIndex]['is_liked'] = !oldLiked;
    });

    // Save local liked set
    await _saveLikedPosts();

    try {
      if (currentLiked) {
        await _service.unlikePost(token, postId);
      } else {
        await _service.likePost(token, postId);
      }
      // Update cache after successful like
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, json.encode(_posts));
    } catch (e) {
      // Rollback
      setState(() {
        if (oldLiked) {
          _likedPostIds.add(postId);
          _posts[postIndex]['like_count'] = oldCount;
        } else {
          _likedPostIds.remove(postId);
          _posts[postIndex]['like_count'] = oldCount;
        }
        _posts[postIndex]['is_liked'] = oldLiked;
      });
      await _saveLikedPosts();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update like: $e')));
    }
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _service.deletePost(token, postId);
      setState(() {
        _posts.removeWhere((p) => p['post_id'] == postId);
        _likedPostIds.remove(postId);
      });
      await _saveLikedPosts();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, json.encode(_posts));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Post deleted')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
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

  Future<void> _onReportPost(int postId) async {
    final reasonController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Post'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(hintText: 'Reason for reporting'),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Report'),
          ),
        ],
      ),
    );
    if (result != true) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      await _service.reportPost(token, postId, reasonController.text.trim());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post reported. Thank you.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentFarmerId = authProvider.currentUser?.id;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,

      appBar: AppBar(
        title: Text(
          'Community',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: const AssetImage('assets/images/community.jpg'),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Colors.black.withOpacity(0.4),
                BlendMode.darken,
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            color: Colors.white,
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreatePostScreen()),
              );
              if (result == true) {
                await _refresh();
              }
            },
            tooltip: 'Create Post',
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 60,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(_error!),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _refresh,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _posts.length + (_isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _posts.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        final post = _posts[index];
                        final isOwnPost =
                            (post['farmer_id'].toString() == currentFarmerId);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: PostCard(
                            post: post,
                            isOwnPost: isOwnPost,
                            onLikeToggle: () => _onLikeToggled(
                              post['post_id'],
                              post['is_liked'] ?? false,
                            ),
                            onDelete: () => _onDeletePost(post['post_id']),
                            onEdit: () => _onEditPost(post),
                            onReport: () => _onReportPost(post['post_id']),
                            onCommentsTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      CommentsScreen(postId: post['post_id']),
                                ),
                              );
                            },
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

class PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final bool isOwnPost;
  final VoidCallback onLikeToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onReport;
  final VoidCallback onCommentsTap;

  const PostCard({
    super.key,
    required this.post,
    required this.isOwnPost,
    required this.onLikeToggle,
    required this.onDelete,
    required this.onEdit,
    required this.onReport,
    required this.onCommentsTap,
  });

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
    final isLiked = post['is_liked'] ?? false;
    final likeCount = post['like_count'] ?? 0;
    final commentCount = post['comment_count'] ?? 0;
    final isAdmin = post['author_role'] == 'admin';

    final avatarColor = isAdmin
        ? Colors.orange.shade100
        : (isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: isDarkMode ? Colors.grey.shade800 : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: avatarColor,
                  child: Text(
                    (post['farmer_name'] ?? 'U')[0].toUpperCase(),
                    style: TextStyle(
                      color: isAdmin ? Colors.white : Colors.black54,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            post['farmer_name'] ?? 'Farmer',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (isAdmin) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Admin',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        _formatDate(post['created_at']),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                    if (value == 'report') onReport();
                  },
                  itemBuilder: (context) => [
                    if (isOwnPost)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 18),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                    if (isOwnPost)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    if (!isOwnPost)
                      const PopupMenuItem(
                        value: 'report',
                        child: Row(
                          children: [
                            Icon(Icons.flag, size: 18),
                            SizedBox(width: 8),
                            Text('Report'),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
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
                  height: 480,
                  errorBuilder: (_, __, ___) => Container(
                    height: 480,
                    color: Colors.grey.shade300,
                    child: const Center(
                      child: Icon(Icons.broken_image, size: 50),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            // Action buttons (equal spacing)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onLikeToggle,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isLiked ? Icons.favorite : Icons.favorite_border,
                          color: isLiked
                              ? Colors.red
                              : (isDarkMode
                                    ? Colors.white70
                                    : Colors.grey.shade700),
                          size: 22,
                        ),
                        const SizedBox(width: 4),
                        Text('$likeCount'),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onCommentsTap,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.comment_outlined,
                          size: 22,
                          color: isDarkMode
                              ? Colors.white70
                              : Colors.grey.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text('$commentCount'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}