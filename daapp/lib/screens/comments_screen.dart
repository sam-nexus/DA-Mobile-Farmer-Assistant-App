import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../services/community_service.dart';
import 'package:farmer_assistant/providers/language_provider.dart';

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
  final ScrollController _scrollController = ScrollController();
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

  @override
  void dispose() {
    _scrollController.dispose();
    _commentController.dispose();
    super.dispose();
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
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    if (token == null) {
      setState(() {
        _isLoading = false;
        _error = 'not_authenticated';
      });
      return;
    }

    // First, try to load from cache
    final cached = await _loadFromCache();
    if (cached != null && cached.isNotEmpty) {
      cached.sort((a, b) => (a['created_at'] ?? '').compareTo(b['created_at'] ?? ''));
      setState(() {
        _comments = cached;
        _isLoading = false;
        _isOfflineMode = false;
      });
    }

    // Then attempt to fetch fresh data
    try {
      final data = await _service.getComments(token, widget.postId);
      final freshComments = List<Map<String, dynamic>>.from(data['data']);
      // Sort by created_at ascending (oldest first)
      freshComments.sort((a, b) => (a['created_at'] ?? '').compareTo(b['created_at'] ?? ''));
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
          _error = 'unable_to_load_comments';
          _isOfflineMode = true;
        });
      } else {
        setState(() {
          _isLoading = false;
          _isOfflineMode = true;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(lang.getLocalizedString('using_cached_comments')),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  Future<void> _addComment() async {
    final content = _commentController.text.trim();
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lang.getLocalizedString('comment_empty'))),
      );
      return;
    }
    if (content.length > 300) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lang.getLocalizedString('comment_too_long'))),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lang.getLocalizedString('not_authenticated'))),
      );
      return;
    }

    try {
      final newComment = await _service.addComment(token, widget.postId, content);
      final newCommentData = newComment['data'];
      newCommentData['farmer_name'] = authProvider.currentUser?.name ?? 'Farmer';
      setState(() {
        _comments.add(newCommentData);
        _commentController.clear();
        _isOfflineMode = false;
      });
      await _saveToCache(_comments);
      // Scroll to bottom to show the new comment
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.contains('SocketException') || errorMsg.contains('Connection refused')) {
        errorMsg = lang.getLocalizedString('no_internet_connection');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${lang.getLocalizedString('error')}: $errorMsg')),
        );
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _editComment(Map<String, dynamic> comment) async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final controller = TextEditingController(text: comment['content']);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.getLocalizedString('edit_comment')),
        content: TextField(
          controller: controller,
          maxLines: 3,
          maxLength: 300,
          decoration: InputDecoration(hintText: lang.getLocalizedString('edit_your_comment')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(lang.getLocalizedString('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(lang.getLocalizedString('save')),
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
        final index = _comments.indexWhere((c) => c['comment_id'] == comment['comment_id']);
        if (index != -1) _comments[index]['content'] = controller.text.trim();
      });
      await _saveToCache(_comments);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.getLocalizedString('comment_updated'))),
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

  Future<void> _deleteComment(int commentId) async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.getLocalizedString('delete_comment')),
        content: Text(lang.getLocalizedString('delete_comment_confirm')),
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

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      await _service.deleteComment(token, widget.postId, commentId);
      setState(() {
        _comments.removeWhere((c) => c['comment_id'] == commentId);
      });
      await _saveToCache(_comments);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.getLocalizedString('comment_deleted'))),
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
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(title: Text(lang.getLocalizedString('comments'))),
      body: Column(
        children: [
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
                    lang.getLocalizedString('offline_mode_cached_comments'),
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
                            lang.getLocalizedString(_error!),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isDarkMode ? Colors.white70 : Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadComments,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                            ),
                            child: Text(lang.getLocalizedString('retry')),
                          ),
                        ],
                      ),
                    ),
                  )
                : _comments.isEmpty
                ? Center(child: Text(lang.getLocalizedString('no_comments_yet')))
                : ListView.builder(
                    controller: _scrollController,
                    itemCount: _comments.length,
                    itemBuilder: (context, index) {
                      final comment = _comments[index];
                      final isOwnComment = (comment['farmer_id'].toString() == currentFarmerId);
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
                    decoration: InputDecoration(
                      hintText: lang.getLocalizedString('write_a_comment'),
                      border: const OutlineInputBorder(),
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
    final name = comment['farmer_name'] ?? comment['farmerName'] ?? comment['name'] ?? 'Farmer';
    final content = comment['content'];
    final createdAt = comment['created_at'];
    final commentId = comment['comment_id'];

    Color? cardColor;
    if (isExpert) {
      cardColor = isDarkMode
          ? Colors.green.shade900.withOpacity(0.6)
          : Colors.green.shade50;
    } else {
      cardColor = isDarkMode ? Colors.grey.shade800 : Colors.white;
    }

    final alignment = isOwnComment ? Alignment.centerRight : Alignment.centerLeft;
    final margin = isOwnComment
        ? const EdgeInsets.only(left: 60, right: 12, top: 6, bottom: 6)
        : const EdgeInsets.only(left: 12, right: 60, top: 6, bottom: 6);

    return Align(
      alignment: alignment,
      child: Container(
        margin: margin,
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Card(
          color: cardColor,
          elevation: 1.5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 14,
                      backgroundImage: AssetImage('assets/images/proIcon.jpg'),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          if (isExpert)
                            Text(
                              Provider.of<LanguageProvider>(context).getLocalizedString('expert_badge'),
                              style: TextStyle(
                                fontSize: 10,
                                color: isDarkMode ? Colors.green.shade300 : Colors.green.shade800,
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
                  mainAxisAlignment: isOwnComment ? MainAxisAlignment.end : MainAxisAlignment.start,
                  children: [
                    Text(
                      _formatDate(createdAt),
                      style: TextStyle(
                        fontSize: 10,
                        color: isDarkMode ? Colors.white60 : Colors.grey.shade600,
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
                          PopupMenuItem(
                            value: 'edit',
                            child: Text(Provider.of<LanguageProvider>(context).getLocalizedString('edit')),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              Provider.of<LanguageProvider>(context).getLocalizedString('delete'),
                              style: const TextStyle(color: Colors.red),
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