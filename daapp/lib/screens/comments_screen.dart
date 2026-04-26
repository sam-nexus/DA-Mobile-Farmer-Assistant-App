import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../services/community_service.dart';

class CommentsScreen extends StatefulWidget {
  final int postId;
  const CommentsScreen({super.key, required this.postId});

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final CommunityService _service = CommunityService();
  List<Map<String, dynamic>> _comments = [];
  bool _isLoading = true;
  String? _error;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;
  bool _isOfflineMode = false;

  // Cache keys for this post's comments
  static const String _cachePrefix = 'comments_cache_';
  static const String _timestampPrefix = 'comments_timestamp_';
  static const Duration _cacheDuration = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _saveToCache(List<Map<String, dynamic>> comments) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_cachePrefix${widget.postId}';
    final timestampKey = '$_timestampPrefix${widget.postId}';
    await prefs.setString(key, json.encode(comments));
    await prefs.setInt(timestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<List<Map<String, dynamic>>?> _loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_cachePrefix${widget.postId}';
    final timestampKey = '$_timestampPrefix${widget.postId}';
    final cachedJson = prefs.getString(key);
    final timestamp = prefs.getInt(timestampKey);
    if (cachedJson != null && timestamp != null) {
      final age = DateTime.now().millisecondsSinceEpoch - timestamp;
      if (age < _cacheDuration.inMilliseconds) {
        final List<dynamic> decoded = json.decode(cachedJson);
        return decoded.cast<Map<String, dynamic>>();
      }
    }
    return null;
  }

  Future<void> _loadComments() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) {
      setState(() {
        _isLoading = false;
        _error = 'Not authenticated. Please log in again.';
      });
      return;
    }

    // First, try to load from cache
    final cached = await _loadFromCache();
    if (cached != null && cached.isNotEmpty) {
      setState(() {
        _comments = cached;
        _isLoading = false;
        _isOfflineMode = false;
      });
    }

    // Then attempt to fetch fresh data
    try {
      final data = await _service.getComments(token, widget.postId);
      // REVERSE the list so oldest comments are on top
      final freshComments = List<Map<String, dynamic>>.from(
        data['data'],
      ).reversed.toList();
      setState(() {
        _comments = freshComments;
        _isLoading = false;
        _error = null;
        _isOfflineMode = false;
      });
      await _saveToCache(freshComments);
    } catch (e) {
      if (_comments.isEmpty) {
        setState(() {
          _isLoading = false;
          _error =
              'Unable to load comments. Please check your internet connection.';
          _isOfflineMode = true;
        });
      } else {
        setState(() {
          _isLoading = false;
          _isOfflineMode = true;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Using cached comments. Connect to internet for latest updates.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  Future<void> _addComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Comment cannot be empty')));
      return;
    }
    if (content.length > 300) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comment must be 300 characters or less')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Not authenticated')));
      return;
    }

    try {
      final newComment = await _service.addComment(
        token,
        widget.postId,
        content,
      );
      setState(() {
        final newCommentData = newComment['data'];
        // Manually add the current user's name because the API may not return it
        newCommentData['farmer_name'] =
            authProvider.currentUser?.name ?? 'Farmer';
        _comments.add(newCommentData);
        _commentController.clear();
        _isOfflineMode = false;
      });
      await _saveToCache(_comments);
    } catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.contains('SocketException') ||
          errorMsg.contains('Connection refused')) {
        errorMsg = 'No internet connection. Please try again later.';
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $errorMsg')));
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _editComment(Map<String, dynamic> comment) async {
    final controller = TextEditingController(text: comment['content']);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Comment'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          maxLength: 300,
          decoration: const InputDecoration(hintText: 'Edit your comment'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != true) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      await _service.editComment(
        token,
        widget.postId,
        comment['comment_id'],
        controller.text.trim(),
      );
      setState(() {
        final index = _comments.indexWhere(
          (c) => c['comment_id'] == comment['comment_id'],
        );
        if (index != -1) _comments[index]['content'] = controller.text.trim();
      });
      await _saveToCache(_comments);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Comment updated')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteComment(int commentId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Comment'),
        content: const Text('Are you sure?'),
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

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      await _service.deleteComment(token, widget.postId, commentId);
      setState(() {
        _comments.removeWhere((c) => c['comment_id'] == commentId);
      });
      await _saveToCache(_comments);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('MMM d, yyyy • hh:mm a').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentFarmerId = authProvider.currentUser?.id;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: Column(
        children: [
          // Offline indicator (only when using cached data)
          if (_isOfflineMode && _comments.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              color: Colors.orange.withOpacity(0.2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 16, color: Colors.orange),
                  const SizedBox(width: 4),
                  Text(
                    'Offline mode - showing cached comments',
                    style: TextStyle(fontSize: 12, color: Colors.orange[700]),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.wifi_off,
                            size: 60,
                            color: isDarkMode ? Colors.white70 : Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isDarkMode
                                  ? Colors.white70
                                  : Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadComments,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _comments.isEmpty
                ? const Center(child: Text('No comments yet. Be the first!'))
                : ListView.builder(
                    itemCount: _comments.length,
                    itemBuilder: (context, index) {
                      final comment = _comments[index];
                      final isOwnComment =
                          (comment['farmer_id'].toString() == currentFarmerId);
                      final isExpert = comment['author_role'] == 'expert';
                      return _buildCommentCard(
                        comment,
                        isOwnComment,
                        isExpert,
                        isDarkMode,
                        authProvider,
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(
                      hintText: 'Write a comment...',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 300,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _isSubmitting ? null : _addComment,
                  icon: const Icon(Icons.send),
                  color: Theme.of(context).primaryColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentCard(
    Map<String, dynamic> comment,
    bool isOwnComment,
    bool isExpert,
    bool isDarkMode,
    AuthProvider authProvider,
  ) {
    // Debug: print all keys to verify

    final name =
        comment['farmer_name'] ??
        comment['farmerName'] ??
        comment['name'] ??
        'Farmer';
    final content = comment['content'];
    final createdAt = comment['created_at'];
    final commentId = comment['comment_id'];

    // Background color for expert comments (subtle green tint)
    Color? cardColor;
    if (isExpert) {
      cardColor = isDarkMode
          ? Colors.green.shade900.withOpacity(0.6)
          : Colors.green.shade50;
    } else {
      cardColor = isDarkMode ? Colors.grey.shade800 : Colors.white;
    }

    // Content alignment
    final alignment = isOwnComment
        ? Alignment.centerRight
        : Alignment.centerLeft;
    final margin = isOwnComment
        ? const EdgeInsets.only(left: 60, right: 12, top: 6, bottom: 6)
        : const EdgeInsets.only(left: 12, right: 60, top: 6, bottom: 6);

    return Align(
      alignment: alignment,
      child: Container(
        margin: margin,
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Card(
          color: cardColor,
          elevation: 1.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundImage: const AssetImage(
                        'assets/images/proIcon.jpg',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          if (isExpert)
                            Text(
                              'Verified Agricultural Expert',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDarkMode
                                    ? Colors.green.shade300
                                    : Colors.green.shade800,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDarkMode ? Colors.white70 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: isOwnComment
                      ? MainAxisAlignment.end
                      : MainAxisAlignment.start,
                  children: [
                    Text(
                      _formatDate(createdAt),
                      style: TextStyle(
                        fontSize: 10,
                        color: isDarkMode
                            ? Colors.white60
                            : Colors.grey.shade600,
                      ),
                    ),
                    if (isOwnComment) ...[
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') _editComment(comment);
                          if (value == 'delete') _deleteComment(commentId);
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
