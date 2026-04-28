import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/widgets/chat_bubble.dart';
import 'package:farmer_assistant/models/chat.dart';
import 'package:farmer_assistant/services/gemini_service.dart';

// App Colors
class AppColorss {
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color secondaryGreen = Color(0xFF4CAF50);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color lightGray = Color(0xFFF8F9FA);
  static const Color darkGray = Color(0xFF121212);
}

class ChatbotScreen extends StatefulWidget {
  final String? initialQuery;
  const ChatbotScreen({super.key, this.initialQuery});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late GeminiService _geminiService;

  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isTyping = false;
  bool _hasProcessedInitialQuery = false;

  // Session management for history
  String? _currentSessionId;
  List<Map<String, dynamic>> _sessions = [];

  static const String _sessionsKey = 'chat_sessions';

  @override
  void initState() {
    super.initState();
    _geminiService = GeminiService();
    _loadSessionsAndHistory();
  }

  void _createNewChat() {
    // The current session is already saved automatically after each message.
    // Just start a fresh session.
    _startNewSession();
    // Scroll to bottom after rebuilding
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  Future<void> _loadSessionsAndHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? sessionsJson = prefs.getString(_sessionsKey);
    if (sessionsJson != null) {
      final List<dynamic> decoded = json.decode(sessionsJson);
      _sessions = decoded.cast<Map<String, dynamic>>();
    }

    // If there is an initial query, treat as a new session without loading previous
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _startNewSession();
      return;
    }

    // Load the most recent session (if any)
    if (_sessions.isNotEmpty) {
      final lastSession = _sessions.last;
      _currentSessionId = lastSession['id'];
      final List<dynamic> messagesJson = lastSession['messages'];
      _messages = messagesJson
          .map((json) => ChatMessage.fromJson(json))
          .toList();
      setState(() {});
    } else {
      _startNewSession();
    }
  }

  void _startNewSession() {
    _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    _messages = [];
    _addWelcomeMessage();
  }

  void _addWelcomeMessage() {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    _messages.add(
      ChatMessage(
        id: 'welcome_${DateTime.now().millisecondsSinceEpoch}',
        text: languageProvider.getLocalizedString('chat_welcome'),
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
    setState(() {});
    _saveCurrentSession();
  }

  Future<void> _saveCurrentSession() async {
    if (_currentSessionId == null) return;
    final prefs = await SharedPreferences.getInstance();

    // Generate a title: first user message or first few words of welcome
    String title =
        'Chat ${DateTime.now().toLocal().toString().substring(0, 10)}';
    final firstUserMsg = _messages.firstWhere(
      (m) => m.isUser,
      orElse: () => _messages.first,
    );
    if (firstUserMsg.isUser && firstUserMsg.text.isNotEmpty) {
      title = firstUserMsg.text.length > 30
          ? '${firstUserMsg.text.substring(0, 30)}...'
          : firstUserMsg.text;
    } else if (_messages.isNotEmpty && !_messages.first.isUser) {
      title =
          'Conversation ${_messages.first.timestamp.toLocal().toString().substring(0, 10)}';
    }

    final sessionMap = {
      'id': _currentSessionId,
      'title': title,
      'timestamp': DateTime.now().toIso8601String(),
      'messages': _messages.map((m) => m.toJson()).toList(),
    };

    // Update or add session
    final existingIndex = _sessions.indexWhere(
      (s) => s['id'] == _currentSessionId,
    );
    if (existingIndex != -1) {
      _sessions[existingIndex] = sessionMap;
    } else {
      _sessions.add(sessionMap);
    }

    await prefs.setString(_sessionsKey, json.encode(_sessions));
  }

  Future<void> _loadSession(String sessionId) async {
    final session = _sessions.firstWhere((s) => s['id'] == sessionId);
    setState(() {
      _currentSessionId = sessionId;
      _messages = (session['messages'] as List<dynamic>)
          .map((json) => ChatMessage.fromJson(json))
          .toList();
      _isLoading = false;
      _isTyping = false;
    });
    _scrollToBottom();
    // Do not save again immediately
  }

  Future<void> _deleteSession(String sessionId) async {
    _sessions.removeWhere((s) => s['id'] == sessionId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionsKey, json.encode(_sessions));
    if (sessionId == _currentSessionId) {
      // Current chat deleted, start a new one
      _startNewSession();
    }
    setState(() {});
  }

  Future<void> _clearCurrentChat() async {
    // Remove current session from list
    if (_currentSessionId != null) {
      await _deleteSession(_currentSessionId!);
    }
    _startNewSession();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Current chat cleared'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_messages.isEmpty &&
        _currentSessionId == null &&
        widget.initialQuery == null) {
      _addWelcomeMessage();
    }
    if (!_hasProcessedInitialQuery &&
        widget.initialQuery != null &&
        widget.initialQuery!.isNotEmpty) {
      _hasProcessedInitialQuery = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendInitialQuery(
          Provider.of<LanguageProvider>(context, listen: false),
          widget.initialQuery!,
        );
      });
    }
  }

  Future<void> _sendInitialQuery(
    LanguageProvider languageProvider,
    String query,
  ) async {
    _messages.add(
      ChatMessage(
        id: 'user_init_${DateTime.now().millisecondsSinceEpoch}',
        text: query,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );
    setState(() {
      _isLoading = true;
      _isTyping = true;
    });
    _scrollToBottom();
    await _saveCurrentSession();

    try {
      final response = await _geminiService.getFarmingResponse(query);
      _messages.add(
        ChatMessage(
          id: 'ai_init_${DateTime.now().millisecondsSinceEpoch}',
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
      setState(() {
        _isLoading = false;
        _isTyping = false;
      });
      await _saveCurrentSession();
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isTyping = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(languageProvider.getLocalizedString('ai_error')),
          backgroundColor: Colors.red,
        ),
      );
      debugPrint('Error: $e');
    }
  }

  Future<void> _sendMessage(LanguageProvider languageProvider) async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isLoading) return;

    _messages.add(
      ChatMessage(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );
    setState(() {
      _isLoading = true;
      _isTyping = true;
    });
    _messageController.clear();
    _focusNode.unfocus();
    _scrollToBottom();
    await _saveCurrentSession();

    try {
      final response = await _geminiService.getFarmingResponse(text);
      _messages.add(
        ChatMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
      setState(() {
        _isLoading = false;
        _isTyping = false;
      });
      await _saveCurrentSession();
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isTyping = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(languageProvider.getLocalizedString('ai_error')),
          backgroundColor: Colors.red,
        ),
      );
      debugPrint('Error: $e');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showChatHistory() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (ctx, scrollController) => Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Chat History',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _sessions.isEmpty
                  ? const Center(child: Text('No saved conversations'))
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: _sessions.length,
                      itemBuilder: (ctx, index) {
                        final session =
                            _sessions[_sessions.length -
                                1 -
                                index]; // newest first
                        final isActive = session['id'] == _currentSessionId;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isActive
                                ? Colors.green
                                : Colors.grey,
                            child: Icon(Icons.chat, color: Colors.white),
                          ),
                          title: Text(
                            session['title'],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            DateTime.tryParse(
                                  session['timestamp'],
                                )?.toLocal().toString().substring(0, 16) ??
                                'Unknown date',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: isActive
                              ? const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                )
                              : IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () {
                                    _deleteSession(session['id']);
                                    if (session['id'] == _currentSessionId) {
                                      Navigator.pop(ctx);
                                      _startNewSession();
                                    }
                                  },
                                ),
                          onTap: () {
                            _loadSession(session['id']);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final double appBarTitleSize = screenHeight * 0.020;
    final double appBarSubtitleSize = screenHeight * 0.016;
    final double inputHintSize = screenHeight * 0.016;
    final double inputTextSize = screenHeight * 0.016;
    final double sendButtonSize = screenHeight * 0.02;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(
          screenHeight * 0.07 + MediaQuery.of(context).padding.top,
        ),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            color: isDarkMode ? Colors.black : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: isDarkMode
                    ? const Color(0xFF333333)
                    : const Color(0xFFEEEEEE),
                width: 1,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.03,
              vertical: screenHeight * 0.01,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    size: screenHeight * 0.030,
                    color: isDarkMode
                        ? Colors.white70
                        : const Color(0xFF666666),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                Container(
                  width: screenHeight * 0.04,
                  height: screenHeight * 0.04,
                  decoration: BoxDecoration(
                    color: AppColorss.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.chat,
                      color: Colors.white,
                      size: screenHeight * 0.02,
                    ),
                  ),
                ),
                SizedBox(width: screenWidth * 0.03),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        languageProvider.getLocalizedString('farm_assistant'),
                        style: TextStyle(
                          fontSize: appBarTitleSize,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode ? Colors.white : Colors.black,
                        ),
                      ),
                      Text(
                        _isTyping
                            ? languageProvider.getLocalizedString('typing')
                            : languageProvider.getLocalizedString(
                                'online_real_time',
                              ),
                        style: TextStyle(
                          fontSize: appBarSubtitleSize,
                          color: _isTyping
                              ? AppColorss.primaryGreen
                              : (isDarkMode
                                    ? const Color(0xFFAAAAAA)
                                    : const Color(0xFF666666)),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert,
                    size: screenHeight * 0.022,
                    color: isDarkMode
                        ? Colors.white70
                        : const Color(0xFF666666),
                  ),
                  onSelected: (value) {
                    if (value == 'history') _showChatHistory();
                    if (value == 'clear') _clearCurrentChat();
                    if (value == 'new_chat') _createNewChat();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'new_chat',
                      child: Row(
                        children: [
                          Icon(Icons.add_comment),
                          SizedBox(width: 8),
                          Text('New Chat'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'history',
                      child: Row(
                        children: [
                          Icon(Icons.history),
                          SizedBox(width: 8),
                          Text('Chat History'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'clear',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Clear Chat'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: isDarkMode ? Colors.black : AppColorss.lightGray,
              child: ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.03,
                  vertical: screenHeight * 0.01,
                ),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  return ChatBubble(
                    message: message.text,
                    isUser: message.isUser,
                    time: message.formattedTime,
                    imageUrl: message.imageUrl,
                  );
                },
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              screenWidth * 0.03,
              screenHeight * 0.01,
              screenWidth * 0.03,
              screenHeight * 0.015,
            ),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.black : Colors.white,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.attach_file,
                    size: screenHeight * 0.022,
                    color: _isLoading
                        ? (isDarkMode
                              ? Colors.grey.shade700
                              : Colors.grey.shade400)
                        : (isDarkMode
                              ? Colors.white70
                              : const Color(0xFF666666)),
                  ),
                  onPressed: _isLoading
                      ? null
                      : () => _attachFile(context, languageProvider),
                ),
                Expanded(
                  child: Container(
                    constraints: BoxConstraints(maxHeight: screenHeight * 0.12),
                    decoration: BoxDecoration(
                      color: isDarkMode
                          ? const Color(0xFF1A1A1A)
                          : const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      controller: _messageController,
                      focusNode: _focusNode,
                      enabled: !_isLoading,
                      decoration: InputDecoration(
                        hintText: languageProvider.getLocalizedString(
                          'ask_about_farming',
                        ),
                        border: InputBorder.none,
                        hintStyle: TextStyle(
                          fontSize: inputHintSize,
                          color: isDarkMode
                              ? const Color(0xFF888888)
                              : const Color(0xFF999999),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: inputTextSize,
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                      maxLines: null,
                      minLines: 1,
                      onSubmitted: (_) => _sendMessage(languageProvider),
                    ),
                  ),
                ),
                SizedBox(width: screenWidth * 0.02),
                Container(
                  width: screenHeight * 0.045,
                  height: screenHeight * 0.045,
                  decoration: BoxDecoration(
                    color: _isLoading ? Colors.grey : AppColorss.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                  child: _isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : IconButton(
                          icon: Icon(
                            Icons.send,
                            color: Colors.white,
                            size: sendButtonSize,
                          ),
                          onPressed: () => _sendMessage(languageProvider),
                          padding: EdgeInsets.zero,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _attachFile(BuildContext context, LanguageProvider languageProvider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          languageProvider.getLocalizedString('attachment_coming_soon'),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}

// Add toJson / fromJson methods to ChatMessage model (if not already present)
extension ChatMessageJson on ChatMessage {
  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'isUser': isUser,
    'timestamp': timestamp.toIso8601String(),
    'imageUrl': imageUrl,
  };

  static ChatMessage fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'],
    text: json['text'],
    isUser: json['isUser'],
    timestamp: DateTime.parse(json['timestamp']),
    imageUrl: json['imageUrl'],
  );
}
