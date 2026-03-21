import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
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

  // Focus nodes for password fields
  final FocusNode _passwordFocusNode = FocusNode();

  String _selectedRegion = AppConstants.regions[0];
  String _selectedLanguage = 'English';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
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
    _passwordFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleRegister(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.register(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
      password: _passwordController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      _showSnackBar(context, 'registration_success', backgroundColor: Colors.green);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainAppScreen()),
        (route) => false,
      );
    } else {
      // On failure, clear password fields and focus on password field
      _passwordController.clear();
      _confirmPasswordController.clear();
      _showSnackBar(context, authProvider.errorMessage ?? 'registration_failed');
      // Focus on the password field
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          FocusScope.of(context).requestFocus(_passwordFocusNode);
        }
      });
    }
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
                // Logo/Header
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
                              color: theme.primaryColor.withValues(alpha: 0.1),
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
                        color: isDarkMode
                            ? Colors.grey[400]?.withValues(alpha: 1.0)
                            : Colors.grey[600]?.withValues(alpha: 1.0),
                        fontSize: responsiveFontSize,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: responsivePadding * 1.5),

                // Form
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
                            fillColor: isDarkMode
                                ? Colors.grey[800]?.withValues(alpha: 1.0)
                                : Colors.grey[50]?.withValues(alpha: 1.0),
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
                            fillColor: isDarkMode
                                ? Colors.grey[800]?.withValues(alpha: 1.0)
                                : Colors.grey[50]?.withValues(alpha: 1.0),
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

                        // Email (optional)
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
                            fillColor: isDarkMode
                                ? Colors.grey[800]?.withValues(alpha: 1.0)
                                : Colors.grey[50]?.withValues(alpha: 1.0),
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
                            color: isDarkMode
                                ? Colors.grey[800]?.withValues(alpha: 1.0)
                                : Colors.grey[50]?.withValues(alpha: 1.0),
                            border: Border.all(
                              color: isDarkMode
                                  ? Colors.grey.shade700.withValues(alpha: 1.0)
                                  : Colors.grey.shade300.withValues(alpha: 1.0),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedRegion,
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedRegion = value);
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Region',
                                prefixIcon: Icon(Icons.location_on),
                                border: InputBorder.none,
                              ),
                              items: AppConstants.regions.map((region) {
                                return DropdownMenuItem<String>(
                                  value: region,
                                  child: Text(region,
                                      style: TextStyle(fontSize: responsiveFontSize)),
                                );
                              }).toList(),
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
                              dropdownColor: isDarkMode
                                  ? Colors.grey[900]?.withValues(alpha: 1.0)
                                  : Colors.white,
                              icon: Icon(Icons.arrow_drop_down, color: theme.primaryColor),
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
                            color: isDarkMode
                                ? Colors.grey[800]?.withValues(alpha: 1.0)
                                : Colors.grey[50]?.withValues(alpha: 1.0),
                            border: Border.all(
                              color: isDarkMode
                                  ? Colors.grey.shade700.withValues(alpha: 1.0)
                                  : Colors.grey.shade300.withValues(alpha: 1.0),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedLanguage,
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedLanguage = value);
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Preferred Language',
                                prefixIcon: Icon(Icons.language),
                                border: InputBorder.none,
                              ),
                              items: [
                                DropdownMenuItem(
                                    value: 'English',
                                    child: Text(languageProvider.getLocalizedString('english'),
                                        style: TextStyle(fontSize: responsiveFontSize))),
                                DropdownMenuItem(
                                    value: 'አማርኛ',
                                    child: Text(languageProvider.getLocalizedString('amharic'),
                                        style: TextStyle(fontSize: responsiveFontSize))),
                                DropdownMenuItem(
                                    value: 'Afaan Oromoo',
                                    child: Text(languageProvider.getLocalizedString('afanOromo'),
                                        style: TextStyle(fontSize: responsiveFontSize))),
                              ],
                              style: TextStyle(
                                fontSize: responsiveFontSize,
                                color: theme.colorScheme.onSurface,
                              ),
                              dropdownColor: isDarkMode
                                  ? Colors.grey[900]?.withValues(alpha: 1.0)
                                  : Colors.white,
                              icon: Icon(Icons.arrow_drop_down, color: theme.primaryColor),
                              isExpanded: true,
                            ),
                          ),
                        ),
                        SizedBox(height: responsivePadding),

                        // Password Field
                        TextFormField(
                          controller: _passwordController,
                          focusNode: _passwordFocusNode,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: languageProvider.getLocalizedString('password'),
                            prefixIcon: const Icon(Icons.lock),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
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
                            fillColor: isDarkMode
                                ? Colors.grey[800]?.withValues(alpha: 1.0)
                                : Colors.grey[50]?.withValues(alpha: 1.0),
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
                                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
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
                            fillColor: isDarkMode
                                ? Colors.grey[800]?.withValues(alpha: 1.0)
                                : Colors.grey[50]?.withValues(alpha: 1.0),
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

                        // Error message
                        if (authProvider.errorMessage != null)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(responsivePadding * 0.75),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: Colors.red.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline,
                                    color: Colors.red, size: responsiveFontSize + 2),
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
                                      const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(Colors.white),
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

                        // Login link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              languageProvider.getLocalizedString('already_have_account'),
                              style: TextStyle(
                                color: isDarkMode
                                    ? Colors.grey[400]?.withValues(alpha: 1.0)
                                    : Colors.grey[600]?.withValues(alpha: 1.0),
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