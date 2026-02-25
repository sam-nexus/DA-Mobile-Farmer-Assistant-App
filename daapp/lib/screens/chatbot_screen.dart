import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';

// App Colors
class AppColors {
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color secondaryGreen = Color(0xFF4CAF50);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color lightGray = Color(0xFFF8F9FA);
  static const Color darkGray = Color(0xFF121212);
}

// Chat Message Model
class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? imageUrl;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.imageUrl,
  });

  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    return '${difference.inDays}d';
  }
}

// Chat Question Model
class ChatQuestion {
  final String id;
  final String text;
  final IconData icon;

  ChatQuestion({
    required this.id,
    required this.text,
    required this.icon,
  });
}

// Main Chat Screen
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  
  List<ChatMessage> _messages = [];
  List<ChatQuestion> _quickQuestions = [];

  @override
  void initState() {
    super.initState();
    // Initialize messages and questions in didChangeDependencies
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final languageProvider = Provider.of<LanguageProvider>(context, listen: true);
    _updateLocalizedData(languageProvider);
  }

  void _updateLocalizedData(LanguageProvider languageProvider) {
    // Update messages
    if (_messages.isEmpty) {
      _messages = _getChatHistory(languageProvider);
    } else {
      // Update existing messages (only system messages)
      for (int i = 0; i < _messages.length; i++) {
        if (!_messages[i].isUser) {
          final localizedText = _getLocalizedAIResponse(_messages[i].text, languageProvider);
          _messages[i] = ChatMessage(
            id: _messages[i].id,
            text: localizedText,
            isUser: _messages[i].isUser,
            timestamp: _messages[i].timestamp,
            imageUrl: _messages[i].imageUrl,
          );
        }
      }
    }
    
    // Update quick questions
    _quickQuestions = _getQuickQuestions(languageProvider);
  }

  List<ChatMessage> _getChatHistory(LanguageProvider languageProvider) {
    return [
      ChatMessage(
        id: '1',
        text: languageProvider.getLocalizedString('chat_welcome'),
        isUser: false,
        timestamp: DateTime.now().subtract(const Duration(minutes: 10)),
      ),
      ChatMessage(
        id: '2',
        text: languageProvider.getLocalizedString('chat_question_maize'),
        isUser: true,
        timestamp: DateTime.now().subtract(const Duration(minutes: 9)),
      ),
      ChatMessage(
        id: '3',
        text: languageProvider.getLocalizedString('chat_response_maize'),
        isUser: false,
        timestamp: DateTime.now().subtract(const Duration(minutes: 8)),
      ),
      ChatMessage(
        id: '4',
        text: languageProvider.getLocalizedString('chat_question_pest'),
        isUser: true,
        timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    ];
  }

  List<ChatQuestion> _getQuickQuestions(LanguageProvider languageProvider) {
    return [
      ChatQuestion(
        id: '1',
        text: languageProvider.getLocalizedString('quick_plant_season'),
        icon: Icons.calendar_today,
      ),
      ChatQuestion(
        id: '2',
        text: languageProvider.getLocalizedString('quick_pest_control'),
        icon: Icons.bug_report,
      ),
      ChatQuestion(
        id: '3',
        text: languageProvider.getLocalizedString('quick_soil_care'),
        icon: Icons.grass,
      ),
      ChatQuestion(
        id: '4',
        text: languageProvider.getLocalizedString('quick_irrigation'),
        icon: Icons.water_drop,
      ),
      ChatQuestion(
        id: '5',
        text: languageProvider.getLocalizedString('quick_fertilizers'),
        icon: Icons.eco,
      ),
      ChatQuestion(
        id: '6',
        text: languageProvider.getLocalizedString('quick_harvest'),
        icon: Icons.schedule,
      ),
      ChatQuestion(
        id: '7',
        text: languageProvider.getLocalizedString('quick_weather'),
        icon: Icons.cloud,
      ),
      ChatQuestion(
        id: '8',
        text: languageProvider.getLocalizedString('quick_crop_rotation'),
        icon: Icons.autorenew,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Calculate card sizes based on screen dimensions
    final cardWidth = screenWidth * 0.28;
    final cardHeight = screenHeight * 0.1;
    final sectionHeight = screenHeight * 0.14;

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
                // Back Button
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    size: screenHeight * 0.022,
                    color: isDarkMode ? Colors.white70 : const Color(0xFF666666),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(minWidth: screenHeight * 0.04),
                ),
                Container(
                  width: screenHeight * 0.04,
                  height: screenHeight * 0.04,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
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
                          fontSize: screenHeight * 0.018,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode ? Colors.white : Colors.black,
                        ),
                      ),
                      Text(
                        languageProvider.getLocalizedString('online_real_time'),
                        style: TextStyle(
                          fontSize: screenHeight * 0.013,
                          color: isDarkMode ? const Color(0xFFAAAAAA) : const Color(0xFF666666),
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
              color: isDarkMode ? Colors.black : AppColors.lightGray,
              child: ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.03,
                  vertical: screenHeight * 0.01,
                ),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  return _buildChatBubble(message, theme, screenWidth);
                },
              ),
            ),
          ),

          // Quick Questions
          Container(
            height: sectionHeight,
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.03,
              vertical: screenHeight * 0.008,
            ),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.black : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDarkMode ? const Color(0xFF333333) : const Color(0xFFEEEEEE),
                  width: 1,
                ),
                bottom: BorderSide(
                  color: isDarkMode ? const Color(0xFF333333) : const Color(0xFFEEEEEE),
                  width: 1,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.01,
                    vertical: screenHeight * 0.004,
                  ),
                  child: Text(
                    languageProvider.getLocalizedString('quick_questions'),
                    style: TextStyle(
                      fontSize: screenHeight * 0.015,
                      fontWeight: FontWeight.w600,
                      color: isDarkMode ? Colors.white70 : const Color(0xFF555555),
                    ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.004),
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _quickQuestions.length,
                    itemBuilder: (context, index) {
                      final question = _quickQuestions[index];
                      return Padding(
                        padding: EdgeInsets.only(right: screenWidth * 0.02),
                        child: _buildQuickQuestion(
                          question,
                          theme,
                          cardWidth,
                          cardHeight,
                        ),
                      );
                    },
                  ),
                ),
              ],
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
                    color: isDarkMode ? Colors.white70 : const Color(0xFF666666),
                  ),
                  onPressed: () => _attachFile(context, languageProvider),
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
                            decoration: InputDecoration(
                              hintText: languageProvider.getLocalizedString('ask_about_farming'),
                              border: InputBorder.none,
                              hintStyle: TextStyle(
                                fontSize: screenHeight * 0.016,
                                color: isDarkMode
                                    ? const Color(0xFF888888)
                                    : const Color(0xFF999999),
                              ),
                            ),
                            style: TextStyle(
                              fontSize: screenHeight * 0.016,
                              color: isDarkMode ? Colors.white : Colors.black,
                            ),
                            maxLines: null,
                            minLines: 1,
                            onSubmitted: (value) => _sendMessage(languageProvider),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.mic,
                            size: screenHeight * 0.022,
                            color: AppColors.primaryGreen,
                          ),
                          onPressed: () => _startVoiceInput(context, languageProvider),
                          padding: EdgeInsets.all(screenHeight * 0.008),
                          constraints: BoxConstraints(minWidth: screenHeight * 0.04),
                        ),
                      ],
                    ),
                  ),
                ),

                // Send Button
                SizedBox(width: screenWidth * 0.02),
                Container(
                  width: screenHeight * 0.045,
                  height: screenHeight * 0.045,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.send,
                      color: Colors.white,
                      size: screenHeight * 0.02,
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

  Widget _buildChatBubble(ChatMessage message, ThemeData theme, double screenWidth) {
    final isUser = message.isUser;
    final isDarkMode = theme.brightness == Brightness.dark;
    final fontSize = screenWidth * 0.037;

    return Container(
      margin: EdgeInsets.only(bottom: screenWidth * 0.03),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser)
            Container(
              width: screenWidth * 0.07,
              height: screenWidth * 0.07,
              margin: EdgeInsets.only(top: 2, right: screenWidth * 0.02),
              decoration: const BoxDecoration(
                color: AppColors.primaryGreen,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.agriculture,
                  color: Colors.white,
                  size: screenWidth * 0.035,
                ),
              ),
            ),
          
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: screenWidth * 0.75,
              ),
              child: Column(
                crossAxisAlignment:
                    isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth * 0.03,
                      vertical: screenWidth * 0.025,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppColors.primaryGreen
                          : isDarkMode
                              ? const Color(0xFF222222)
                              : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(screenWidth * 0.04),
                        topRight: Radius.circular(screenWidth * 0.04),
                        bottomLeft: isUser
                            ? Radius.circular(screenWidth * 0.04)
                            : Radius.circular(screenWidth * 0.01),
                        bottomRight: isUser
                            ? Radius.circular(screenWidth * 0.01)
                            : Radius.circular(screenWidth * 0.04),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      message.text,
                      style: TextStyle(
                        fontSize: fontSize,
                        color: isUser
                            ? Colors.white
                            : isDarkMode
                                ? Colors.white
                                : Colors.black,
                        height: 1.4,
                      ),
                    ),
                  ),
                  SizedBox(height: screenWidth * 0.01),
                  Padding(
                    padding: EdgeInsets.only(
                      left: isUser ? 0 : screenWidth * 0.02,
                      right: isUser ? screenWidth * 0.02 : 0,
                    ),
                    child: Text(
                      message.formattedTime,
                      style: TextStyle(
                        fontSize: screenWidth * 0.028,
                        color: isDarkMode ? const Color(0xFF888888) : const Color(0xFF777777),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          if (isUser)
            Container(
              width: screenWidth * 0.07,
              height: screenWidth * 0.07,
              margin: EdgeInsets.only(top: 2, left: screenWidth * 0.02),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF333333) : const Color(0xFFDDDDDD),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: screenWidth * 0.035,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickQuestion(
    ChatQuestion question,
    ThemeData theme,
    double cardWidth,
    double cardHeight,
  ) {
    final isDarkMode = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => _sendQuickQuestion(question.text),
      child: Container(
        width: cardWidth,
        height: cardHeight,
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF222222) : Colors.white,
          borderRadius: BorderRadius.circular(cardWidth * 0.08),
          border: Border.all(
            color: isDarkMode ? const Color(0xFF333333) : const Color(0xFFEEEEEE),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: cardHeight * 0.35,
              height: cardHeight * 0.35,
              margin: EdgeInsets.only(bottom: cardHeight * 0.02),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(cardWidth * 0.04),
              ),
              child: Center(
                child: Icon(
                  question.icon,
                  color: AppColors.primaryGreen,
                  size: cardHeight * 0.22,
                ),
              ),
            ),
            Container(
              height: cardHeight * 0.4,
              padding: EdgeInsets.symmetric(horizontal: cardWidth * 0.03),
              child: Center(
                child: Text(
                  question.text,
                  style: TextStyle(
                    fontSize: cardWidth * 0.085,
                    fontWeight: FontWeight.w500,
                    color: isDarkMode ? Colors.white70 : const Color(0xFF333333),
                    height: 1.15,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendMessage([LanguageProvider? languageProvider]) {
    languageProvider ??= Provider.of<LanguageProvider>(context, listen: false);
    
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    // Add user message
    setState(() {
      _messages.add(ChatMessage(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
    });

    // Clear input
    _messageController.clear();
    _focusNode.unfocus();

    // Simulate AI response
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _messages.add(ChatMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          text: _getAIResponse(text, languageProvider!),
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });

      // Scroll to bottom
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    });
  }

  void _sendQuickQuestion(String question) {
    _messageController.text = question;
    _sendMessage();
  }

  String _getAIResponse(String userMessage, LanguageProvider languageProvider) {
    final lowerMessage = userMessage.toLowerCase();

    if (lowerMessage.contains('plant') && lowerMessage.contains('maize')) {
      return languageProvider.getLocalizedString('ai_response_maize');
    } else if (lowerMessage.contains('pest') ||
        lowerMessage.contains('insect')) {
      return languageProvider.getLocalizedString('ai_response_pest');
    } else if (lowerMessage.contains('water') ||
        lowerMessage.contains('irrigat')) {
      return languageProvider.getLocalizedString('ai_response_irrigation');
    } else if (lowerMessage.contains('soil') ||
        lowerMessage.contains('fertiliz')) {
      return languageProvider.getLocalizedString('ai_response_soil');
    } else if (lowerMessage.contains('weather') ||
        lowerMessage.contains('rain')) {
      return languageProvider.getLocalizedString('ai_response_weather');
    } else if (lowerMessage.contains('harvest') ||
        lowerMessage.contains('yield')) {
      return languageProvider.getLocalizedString('ai_response_harvest');
    } else {
      return languageProvider.getLocalizedString('ai_response_general');
    }
  }

  String _getLocalizedAIResponse(String originalResponse, LanguageProvider languageProvider) {
    // Map original English responses to localized ones
    final responseMap = {
      'The best time to plant maize in Ethiopia is during the main rainy season from June to July. Make sure soil temperature is above 15°C.':
        languageProvider.getLocalizedString('ai_response_maize'),
      'Hello! I\'m your AI Farming Assistant. How can I help you today?':
        languageProvider.getLocalizedString('chat_welcome'),
    };

    return responseMap[originalResponse] ?? originalResponse;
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
                  id: 'welcome',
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

  void _startVoiceInput(BuildContext context, LanguageProvider languageProvider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(languageProvider.getLocalizedString('voice_input_coming_soon')),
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