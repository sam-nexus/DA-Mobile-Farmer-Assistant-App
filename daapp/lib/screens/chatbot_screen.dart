import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

  @override
  void initState() {
    super.initState();
    _geminiService = GeminiService();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final languageProvider = Provider.of<LanguageProvider>(context, listen: true);

    if (_messages.isEmpty) {
      _messages = [
        ChatMessage(
          id: 'welcome_${DateTime.now().millisecondsSinceEpoch}',
          text: languageProvider.getLocalizedString('chat_welcome'),
          isUser: false,
          timestamp: DateTime.now(),
        ),
      ];
    }

    // Process initial query if provided and not already processed
    if (!_hasProcessedInitialQuery && widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _hasProcessedInitialQuery = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendInitialQuery(languageProvider, widget.initialQuery!);
      });
    }
  }

  Future<void> _sendInitialQuery(LanguageProvider languageProvider, String query) async {
    // Add user message
    setState(() {
      _messages.add(ChatMessage(
        id: 'user_init_${DateTime.now().millisecondsSinceEpoch}',
        text: query,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      final response = await _geminiService.getFarmingResponse(query);
      setState(() {
        _messages.add(ChatMessage(
          id: 'ai_init_${DateTime.now().millisecondsSinceEpoch}',
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isLoading = false;
        _isTyping = false;
      });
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
          duration: const Duration(seconds: 3),
        ),
      );
      debugPrint('Error getting AI response for initial query: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Responsive font sizes
    final double appBarTitleSize = screenHeight * 0.018;
    final double appBarSubtitleSize = screenHeight * 0.013;
    final double inputHintSize = screenHeight * 0.016;
    final double inputTextSize = screenHeight * 0.016;
    final double sendButtonSize = screenHeight * 0.02;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(screenHeight * 0.07 + MediaQuery.of(context).padding.top),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            color: isDarkMode ? Colors.black : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: isDarkMode ? const Color(0xFF333333) : const Color(0xFFEEEEEE),
                width: 1,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.03, vertical: screenHeight * 0.01),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    size: screenHeight * 0.022,
                    color: isDarkMode ? Colors.white70 : const Color(0xFF666666),
                  ),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(minWidth: screenHeight * 0.04),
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
                      Icons.agriculture,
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
                            : languageProvider.getLocalizedString('online_real_time'),
                        style: TextStyle(
                          fontSize: appBarSubtitleSize,
                          color: _isTyping
                              ? AppColorss.primaryGreen
                              : (isDarkMode ? const Color(0xFFAAAAAA) : const Color(0xFF666666)),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.more_vert,
                    size: screenHeight * 0.022,
                    color: isDarkMode ? Colors.white70 : const Color(0xFF666666),
                  ),
                  onPressed: () => _showMenuOptions(context, languageProvider),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(minWidth: screenHeight * 0.04),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Chat Messages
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

          // Message Input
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
                // Attachment Button
                IconButton(
                  icon: Icon(
                    Icons.attach_file,
                    size: screenHeight * 0.022,
                    color: _isLoading
                        ? (isDarkMode ? Colors.grey.shade700 : Colors.grey.shade400)
                        : (isDarkMode ? Colors.white70 : const Color(0xFF666666)),
                  ),
                  onPressed: _isLoading ? null : () => _attachFile(context, languageProvider),
                  padding: EdgeInsets.all(screenHeight * 0.008),
                  constraints: BoxConstraints(minWidth: screenHeight * 0.04),
                ),

                // Message Input
                Expanded(
                  child: Container(
                    constraints: BoxConstraints(maxHeight: screenHeight * 0.12),
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF1A1A1A) : const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: screenWidth * 0.03),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            focusNode: _focusNode,
                            enabled: !_isLoading,
                            decoration: InputDecoration(
                              hintText: languageProvider.getLocalizedString('ask_about_farming'),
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
                        // Removed microphone button
                      ],
                    ),
                  ),
                ),

                SizedBox(width: screenWidth * 0.02),

                // Send Button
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
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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

  Future<void> _sendMessage(LanguageProvider languageProvider) async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(ChatMessage(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
      _isTyping = true;
    });

    _messageController.clear();
    _focusNode.unfocus();
    _scrollToBottom();

    try {
      final response = await _geminiService.getFarmingResponse(text);

      setState(() {
        _messages.add(ChatMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isLoading = false;
        _isTyping = false;
      });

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
          duration: const Duration(seconds: 3),
        ),
      );

      print('Error getting AI response: $e');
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

  void _showMenuOptions(BuildContext context, LanguageProvider languageProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMenuOption(Icons.history, languageProvider.getLocalizedString('chat_history'), () {
                Navigator.pop(context);
              }),
              _buildMenuOption(Icons.delete_outline, languageProvider.getLocalizedString('clear_chat'), () {
                Navigator.pop(context);
                _clearChat(context, languageProvider);
              }),
              _buildMenuOption(Icons.share, languageProvider.getLocalizedString('share_chat'), () {
                Navigator.pop(context);
              }),
              _buildMenuOption(Icons.settings, languageProvider.getLocalizedString('settings'), () {
                Navigator.pop(context);
              }),
              const SizedBox(height: 8),
              Container(
                height: 6,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuOption(IconData icon, String text, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, size: 22),
      title: Text(text, style: const TextStyle(fontSize: 15)),
      onTap: onTap,
      minLeadingWidth: 24,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    );
  }

  void _clearChat(BuildContext context, LanguageProvider languageProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.getLocalizedString('clear_chat')),
        content: Text(languageProvider.getLocalizedString('clear_chat_confirmation')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.getLocalizedString('cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _messages.clear();
                _messages.add(ChatMessage(
                  id: 'welcome_${DateTime.now().millisecondsSinceEpoch}',
                  text: languageProvider.getLocalizedString('chat_welcome'),
                  isUser: false,
                  timestamp: DateTime.now(),
                ));
              });
            },
            child: Text(
              languageProvider.getLocalizedString('clear'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _attachFile(BuildContext context, LanguageProvider languageProvider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(languageProvider.getLocalizedString('attachment_coming_soon')),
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