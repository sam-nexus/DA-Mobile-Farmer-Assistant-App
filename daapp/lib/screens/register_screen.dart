import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/models/user.dart';
import '../utils/constants.dart';
import 'main_app_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  String _selectedRegion = AppConstants.regions[0];
  String _selectedLanguage = 'English';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeToTerms = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Initialize selected language based on current app language
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      setState(() {
        _selectedLanguage = languageProvider.getCurrentLanguageName();
      });
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      if (!_agreeToTerms) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              Provider.of<LanguageProvider>(context, listen: false)
                  .getLocalizedString('agree_terms'),
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }

      // Close keyboard
      FocusScope.of(context).unfocus();

      setState(() {
        _isLoading = true;
      });

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);

      try {
        final user = User(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
          region: _selectedRegion,
          language: _selectedLanguage,
          profileImage: 'https://i.pravatar.cc/300',
          registrationDate: DateTime.now(),
        );
        
        final success = await authProvider.register(user, _passwordController.text.trim());

        if (success && mounted) {
          // Successful registration - show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(languageProvider.getLocalizedString('registration_success')),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
          
          // Navigate to main app
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const MainAppScreen()),
            (route) => false,
          );
        } else if (mounted) {
          // Show error message if registration failed
          if (authProvider.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(authProvider.errorMessage!),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${languageProvider.getLocalizedString('registration_error')}: $e'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  double _getResponsiveFontSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 12.0;
    if (width < 600) return 14.0;
    if (width < 900) return 15.0;
    return 16.0;
  }

  double _getResponsivePadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 15.0;
    if (width < 600) return 18.0;
    if (width < 900) return 22.0;
    return 32.0;
  }

  double _getCardMaxWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return double.infinity;
    if (width < 900) return 400.0;
    return 500.0;
  }

  double _getFormFieldHeight(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 46.0;
    if (width < 600) return 48.0;
    return 54.0;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    final responsiveFontSize = _getResponsiveFontSize(context);
    final responsivePadding = _getResponsivePadding(context);
    final cardMaxWidth = _getCardMaxWidth(context);
    final formFieldHeight = _getFormFieldHeight(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          languageProvider.getLocalizedString('create_account'),
          style: TextStyle(
            color: theme.primaryColor,
            fontWeight: FontWeight.w600,
            fontSize: responsiveFontSize + 2,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.all(responsivePadding),
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo/Header Section
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipOval(
                      child: Image.asset(
                        'images/appicon.png',
                        width: MediaQuery.of(context).size.width * 0.25,
                        height: MediaQuery.of(context).size.width * 0.25,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: MediaQuery.of(context).size.width * 0.25,
                            height: MediaQuery.of(context).size.width * 0.25,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.primaryColor.withOpacity(0.1),
                            ),
                            child: Icon(
                              Icons.agriculture,
                              size: MediaQuery.of(context).size.width * 0.1,
                              color: theme.primaryColor,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: responsivePadding),
                    Text(
                      languageProvider.getLocalizedString('join_us'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                        fontSize: responsiveFontSize + 4,
                      ),
                    ),
                    SizedBox(height: responsivePadding / 2),
                    Text(
                      languageProvider.getLocalizedString('create_account_description'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        fontSize: responsiveFontSize,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: responsivePadding * 1.5),

                // Registration Form
                Container(
                  constraints: BoxConstraints(maxWidth: cardMaxWidth),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // Name Field
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: languageProvider.getLocalizedString('full_name'),
                            prefixIcon: const Icon(Icons.person),
                            hintText: languageProvider.getLocalizedString('name_hint'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor:
                                isDarkMode ? Colors.grey[800] : Colors.grey[50],
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: formFieldHeight / 4,
                            ),
                          ),
                          keyboardType: TextInputType.name,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return languageProvider.getLocalizedString('name_required');
                            }
                            if (value.trim().length < 2) {
                              return languageProvider.getLocalizedString('name_invalid');
                            }
                            return null;
                          },
                          style: TextStyle(fontSize: responsiveFontSize),
                        ),
                        SizedBox(height: responsivePadding),

                        // Phone Field
                        TextFormField(
                          controller: _phoneController,
                          decoration: InputDecoration(
                            labelText: languageProvider.getLocalizedString('phone_number'),
                            prefixIcon: const Icon(Icons.phone),
                            hintText: languageProvider.getLocalizedString('phone_hint'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor:
                                isDarkMode ? Colors.grey[800] : Colors.grey[50],
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: formFieldHeight / 4,
                            ),
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return languageProvider.getLocalizedString('phone_required');
                            }
                            if (!RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
                              return languageProvider.getLocalizedString('phone_invalid');
                            }
                            return null;
                          },
                          style: TextStyle(fontSize: responsiveFontSize),
                        ),
                        SizedBox(height: responsivePadding),

                        // Email Field
                        TextFormField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            labelText: languageProvider.getLocalizedString('email_optional'),
                            prefixIcon: const Icon(Icons.email),
                            hintText: languageProvider.getLocalizedString('email_hint'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor:
                                isDarkMode ? Colors.grey[800] : Colors.grey[50],
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: formFieldHeight / 4,
                            ),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(fontSize: responsiveFontSize),
                        ),
                        SizedBox(height: responsivePadding),

                        // Region Dropdown
                        Container(
                          height: formFieldHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: isDarkMode ? Colors.grey[800] : Colors.grey[50],
                            border: Border.all(
                              color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedRegion,
                              decoration: InputDecoration(
                                labelText: languageProvider.getLocalizedString('region'),
                                prefixIcon: const Icon(Icons.location_on),
                                border: InputBorder.none,
                                filled: false,
                              ),
                              items: AppConstants.regions.map((region) {
                                return DropdownMenuItem<String>(
                                  value: region,
                                  child: Text(
                                    region,
                                    style: TextStyle(fontSize: responsiveFontSize),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedRegion = value;
                                  });
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return languageProvider.getLocalizedString('region_required');
                                }
                                return null;
                              },
                              style: TextStyle(
                                fontSize: responsiveFontSize,
                                color: theme.colorScheme.onSurface,
                              ),
                              dropdownColor: isDarkMode ? Colors.grey[900] : Colors.white,
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: theme.primaryColor,
                              ),
                              isExpanded: true,
                            ),
                          ),
                        ),
                        SizedBox(height: responsivePadding),

                        // Language Dropdown
                        Container(
                          height: formFieldHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: isDarkMode ? Colors.grey[800] : Colors.grey[50],
                            border: Border.all(
                              color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedLanguage,
                              decoration: InputDecoration(
                                labelText: languageProvider.getLocalizedString('preferred_language'),
                                prefixIcon: const Icon(Icons.language),
                                border: InputBorder.none,
                                filled: false,
                              ),
                              items: [
                                DropdownMenuItem<String>(
                                  value: 'English',
                                  child: Text(
                                    languageProvider.getLocalizedString('english'),
                                    style: TextStyle(fontSize: responsiveFontSize),
                                  ),
                                ),
                                DropdownMenuItem<String>(
                                  value: 'አማርኛ',
                                  child: Text(
                                    languageProvider.getLocalizedString('amharic'),
                                    style: TextStyle(fontSize: responsiveFontSize),
                                  ),
                                ),
                                DropdownMenuItem<String>(
                                  value: 'Afaan Oromoo',
                                  child: Text(
                                    languageProvider.getLocalizedString('afanOromo'),
                                    style: TextStyle(fontSize: responsiveFontSize),
                                  ),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedLanguage = value;
                                  });
                                }
                              },
                              style: TextStyle(
                                fontSize: responsiveFontSize,
                                color: theme.colorScheme.onSurface,
                              ),
                              dropdownColor: isDarkMode ? Colors.grey[900] : Colors.white,
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: theme.primaryColor,
                              ),
                              isExpanded: true,
                            ),
                          ),
                        ),
                        SizedBox(height: responsivePadding),

                        // Password Field
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: languageProvider.getLocalizedString('password'),
                            prefixIcon: const Icon(Icons.lock),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color:
                                    isDarkMode ? Colors.grey[400] : Colors.grey[600],
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor:
                                isDarkMode ? Colors.grey[800] : Colors.grey[50],
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: formFieldHeight / 4,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return languageProvider.getLocalizedString('password_required');
                            }
                            if (value.length < 6) {
                              return languageProvider.getLocalizedString('password_length');
                            }
                            if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d)')
                                .hasMatch(value)) {
                              return languageProvider.getLocalizedString('password_complexity');
                            }
                            return null;
                          },
                          style: TextStyle(fontSize: responsiveFontSize),
                        ),
                        SizedBox(height: responsivePadding),

                        // Confirm Password Field
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          decoration: InputDecoration(
                            labelText: languageProvider.getLocalizedString('confirm_password'),
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color:
                                    isDarkMode ? Colors.grey[400] : Colors.grey[600],
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword = !_obscureConfirmPassword;
                                });
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor:
                                isDarkMode ? Colors.grey[800] : Colors.grey[50],
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: formFieldHeight / 4,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return languageProvider.getLocalizedString('confirm_password_required');
                            }
                            if (value != _passwordController.text) {
                              return languageProvider.getLocalizedString('passwords_not_match');
                            }
                            return null;
                          },
                          style: TextStyle(fontSize: responsiveFontSize),
                        ),
                        SizedBox(height: responsivePadding),

                        // Terms and Conditions
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Transform.scale(
                              scale: 0.9 + (responsiveFontSize / 40),
                              child: Checkbox(
                                value: _agreeToTerms,
                                onChanged: (value) {
                                  setState(() {
                                    _agreeToTerms = value ?? false;
                                  });
                                },
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                activeColor: theme.primaryColor,
                              ),
                            ),
                            SizedBox(width: 4, height: 16,),
                            Expanded(
                              child: GestureDetector(
                                
                                onTap: () {
                                  // Show terms and conditions dialog
                                  showDialog(
                                    
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text(languageProvider.getLocalizedString('terms_and_conditions')),
                                      content: SingleChildScrollView(
                                        child: Text(
                                          languageProvider.getLocalizedString('terms_content'),
                                          style: TextStyle(fontSize: responsiveFontSize),
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: Text(languageProvider.getLocalizedString('agree')),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                child: RichText(
                                  text: TextSpan(
                                    text: languageProvider.getLocalizedString('i_agree_to'),
                                    style: TextStyle(
                                      color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                                      fontSize: responsiveFontSize * 0.9,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: languageProvider.getLocalizedString('terms_and_conditions'),
                                        style: TextStyle(
                                          color: theme.primaryColor,
                                          fontWeight: FontWeight.w600,
                                          fontSize: responsiveFontSize * 0.9,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' ${languageProvider.getLocalizedString('and')} ',
                                        style: TextStyle(
                                          color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                                          fontSize: responsiveFontSize * 0.9,
                                        ),
                                      ),
                                      TextSpan(
                                        text: languageProvider.getLocalizedString('privacy_policy'),
                                        style: TextStyle(
                                          color: theme.primaryColor,
                                          fontWeight: FontWeight.w600,
                                          fontSize: responsiveFontSize * 0.9,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: responsivePadding),

                        // Error Message (if any)
                        if (authProvider.errorMessage != null)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(responsivePadding * 0.75),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.red.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: responsiveFontSize + 2,
                                ),
                                SizedBox(width: responsivePadding / 2),
                                Expanded(
                                  child: Text(
                                    authProvider.errorMessage!,
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontSize: responsiveFontSize * 0.9,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (authProvider.errorMessage != null)
                          SizedBox(height: responsivePadding),

                        // Register Button
                        SizedBox(
                          width: double.infinity,
                          height: 50 + (responsiveFontSize - 14),
                          child: ElevatedButton(
                            onPressed: _isLoading || authProvider.isLoading
                                ? null
                                : () => _handleRegister(context),
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                            child: _isLoading || authProvider.isLoading
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      ),
                                      SizedBox(width: responsivePadding / 2),
                                      Text(
                                        languageProvider.getLocalizedString('creating_account'),
                                        style: TextStyle(
                                          fontSize: responsiveFontSize + 1,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    languageProvider.getLocalizedString('create_account'),
                                    style: TextStyle(
                                      fontSize: responsiveFontSize + 1,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                        SizedBox(height: responsivePadding * 1.5),

                        // Divider
                        Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: isDarkMode
                                    ? Colors.grey[700]
                                    : Colors.grey[300],
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: responsivePadding,
                              ),
                              child: Text(
                                languageProvider.getLocalizedString('or_continue_with'),
                                style: TextStyle(
                                  color: isDarkMode
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                  fontSize: responsiveFontSize * 0.85,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                color: isDarkMode
                                    ? Colors.grey[700]
                                    : Colors.grey[300],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: responsivePadding),

                        // Social Register Buttons
                        Wrap(
                          spacing: responsivePadding / 2,
                          runSpacing: responsivePadding / 2,
                          alignment: WrapAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () {
                                // Handle Google registration
                              },
                              icon: Icon(
                                Icons.g_mobiledata,
                                size: responsiveFontSize + 4,
                                color: theme.primaryColor,
                              ),
                              label: Text(
                                languageProvider.getLocalizedString('google'),
                                style: TextStyle(
                                  color: theme.primaryColor,
                                  fontSize: responsiveFontSize,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: responsivePadding,
                                  vertical: responsivePadding * 0.75,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                side: BorderSide(
                                  color: theme.primaryColor.withOpacity(0.5),
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                // Handle SMS registration
                              },
                              icon: Icon(
                                Icons.phone,
                                size: responsiveFontSize + 4,
                                color: theme.primaryColor,
                              ),
                              label: Text(
                                languageProvider.getLocalizedString('sms'),
                                style: TextStyle(
                                  color: theme.primaryColor,
                                  fontSize: responsiveFontSize,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: responsivePadding,
                                  vertical: responsivePadding * 0.75,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                side: BorderSide(
                                  color: theme.primaryColor.withOpacity(0.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: responsivePadding * 1.5),

                        // Login Link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              languageProvider.getLocalizedString('already_have_account'),
                              style: TextStyle(
                                color: isDarkMode
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                                fontSize: responsiveFontSize,
                              ),
                            ),
                            SizedBox(width: responsivePadding / 4),
                            GestureDetector(
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const LoginScreen(),
                                  ),
                                );
                              },
                              child: Text(
                                languageProvider.getLocalizedString('login'),
                                style: TextStyle(
                                  color: theme.primaryColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: responsiveFontSize,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}