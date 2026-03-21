import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/theme/colors.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _messageController = TextEditingController();
  int _rating = 0;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;
    if (_rating == 0) {
      _showSnackBar(context, 'please_select_rating');
      return;
    }

    setState(() => _isSubmitting = true);

    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    // Show success message (replace with real API call later)
    _showSnackBar(context, 'feedback_thank_you', backgroundColor: Colors.green);
    
    // Optionally clear form
    _nameController.clear();
    _emailController.clear();
    _messageController.clear();
    setState(() => _rating = 0);
  }

  void _showSnackBar(BuildContext context, String messageKey,
      {Color backgroundColor = Colors.red}) {
    if (!mounted) return;
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(lang.getLocalizedString(messageKey)),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Pre‑fill name from logged‑in user if available
    final currentUser = authProvider.currentUser;
    if (_nameController.text.isEmpty && currentUser?.name != null) {
      _nameController.text = currentUser!.name;
    }
    if (_emailController.text.isEmpty && currentUser?.email != null) {
      _emailController.text = currentUser!.email!;
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          languageProvider.getLocalizedString('feedback'),
          style: TextStyle(
            color: theme.primaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.all(screenWidth * 0.05),
            constraints: BoxConstraints(
              minHeight: screenHeight -
                  MediaQuery.of(context).padding.top -
                  kToolbarHeight,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header description
                  Text(
                    languageProvider.getLocalizedString('feedback_description'),
                    style: TextStyle(
                      fontSize: screenWidth * 0.035,
                      color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.03),

                  // Name Field
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: languageProvider.getLocalizedString('full_name'),
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: isDarkMode
                          ? Colors.grey[800]?.withValues(alpha: 1.0)
                          : Colors.grey[50]?.withValues(alpha: 1.0),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return languageProvider.getLocalizedString('name_required');
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: screenHeight * 0.02),

                  // Email Field (optional)
                  TextFormField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: languageProvider.getLocalizedString('email_optional'),
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: isDarkMode
                          ? Colors.grey[800]?.withValues(alpha: 1.0)
                          : Colors.grey[50]?.withValues(alpha: 1.0),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                          return languageProvider.getLocalizedString('email_invalid');
                        }
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: screenHeight * 0.02),

                  // Rating Section
                  Text(
                    languageProvider.getLocalizedString('rate_experience'),
                    style: TextStyle(
                      fontSize: screenWidth * 0.038,
                      fontWeight: FontWeight.w600,
                      color: isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.01),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < _rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: screenWidth * 0.08,
                        ),
                        onPressed: () {
                          setState(() {
                            _rating = index + 1;
                          });
                        },
                      );
                    }),
                  ),
                  SizedBox(height: screenHeight * 0.02),

                  // Message Field
                  TextFormField(
                    controller: _messageController,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: languageProvider.getLocalizedString('your_feedback'),
                      hintText: languageProvider.getLocalizedString('feedback_hint'),
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: isDarkMode
                          ? Colors.grey[800]?.withValues(alpha: 1.0)
                          : Colors.grey[50]?.withValues(alpha: 1.0),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return languageProvider.getLocalizedString('feedback_required');
                      }
                      if (value.length < 10) {
                        return languageProvider.getLocalizedString('feedback_too_short');
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: screenHeight * 0.04),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => _submitFeedback(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              languageProvider.getLocalizedString('submit_feedback'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}