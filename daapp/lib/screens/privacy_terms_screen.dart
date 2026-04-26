import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/theme/colors.dart';

class PrivacyTermsScreen extends StatefulWidget {
  const PrivacyTermsScreen({super.key});

  @override
  State<PrivacyTermsScreen> createState() => _PrivacyTermsScreenState();
}

class _PrivacyTermsScreenState extends State<PrivacyTermsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          languageProvider.getLocalizedString('privacy_and_terms'),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDarkMode ? Colors.white : Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: languageProvider.getLocalizedString('privacy_policy')),
            Tab(text: languageProvider.getLocalizedString('terms_of_service')),
          ],
          indicatorColor: AppColors.primaryGreen,
          labelColor: AppColors.primaryGreen,
          unselectedLabelColor: isDarkMode ? Colors.white70 : Colors.grey.shade600,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildContentCard(languageProvider.getLocalizedString('privacy_content'), isDarkMode),
          _buildContentCard(languageProvider.getLocalizedString('terms_content'), isDarkMode),
        ],
      ),
    );
  }

  Widget _buildContentCard(String content, bool isDarkMode) {
    // Split content by double newline to separate paragraphs
    final paragraphs = content.split('\n').where((p) => p.trim().isNotEmpty).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: isDarkMode ? Colors.grey.shade800 : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: paragraphs.map((paragraph) {
              // Check if the paragraph is a heading (starts with a number and dot)
              final isHeading = paragraph.trim().startsWith(RegExp(r'\d+\.'));
              if (isHeading) {
                return Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                  child: Text(
                    paragraph,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                );
              }
              // Check if it's a bullet point (starts with '-')
              if (paragraph.trim().startsWith('-')) {
                return Padding(
                  padding: const EdgeInsets.only(left: 16, bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          paragraph.trim().substring(1).trim(),
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.4,
                            color: isDarkMode ? Colors.white70 : Colors.grey.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              // Regular text
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  paragraph,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: isDarkMode ? Colors.white70 : Colors.grey.shade800,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}