import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/user.dart';
import '../main.dart';
import '../screens/login_screen.dart';
import '../services/notification_service.dart';

class AuthProvider with ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isInitialized = false;

  // Authentication token
  String? _token;

  // For forgot password flow
  String? _pendingPhone;
  String? _resetToken;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isInitialized => _isInitialized;
  String? get token => _token;

  // Base URL from .env (no trailing slash)
  final String _baseUrl =
      dotenv.env['API_BASE_URL'] ?? 'https://daapp-admin.onrender.com';
  // Full API base with /api appended
  String get _apiUrl => '$_baseUrl/api';

  // Initialize – load saved user and token
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

      if (isLoggedIn) {
        final userId = prefs.getString('userId');
        final userName = prefs.getString('userName');
        final userPhone = prefs.getString('userPhone');
        final userEmail = prefs.getString('userEmail');
        final userRegion = prefs.getString('userRegion');
        final userLanguage = prefs.getString('userLanguage');
        final userImage = prefs.getString('userProfileImage');
        final registrationDate = prefs.getString('registrationDate');
        final token = prefs.getString('auth_token'); // unified key

        if (userId != null && userName != null && userPhone != null) {
          _currentUser = User(
            id: userId,
            name: userName,
            phone: userPhone,
            email: userEmail,
            region: userRegion ?? 'Addis Ababa',
            language: userLanguage ?? 'English',
            authorRole: prefs.getString('role') ?? 'Farmer',
            profileImage: userImage,
            registrationDate: registrationDate != null
                ? DateTime.parse(registrationDate)
                : DateTime.now(),
          );
          _token = token;
        }
      }

      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Initialization failed';
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<bool> login(String phone, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final cleanedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');

      // Validate phone number length
      if (cleanedPhone.length != 10) {
        _errorMessage = 'Phone number must be 10 digits';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Validate phone number prefix (must start with 09 or 07)
      if (!cleanedPhone.startsWith('09') && !cleanedPhone.startsWith('07')) {
        _errorMessage = 'Phone number must start with 09 or 07';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Validate password length
      if (password.length < 6) {
        _errorMessage = 'Password must be at least 6 characters';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final url = Uri.parse('$_apiUrl/auth/farmer/login');
      debugPrint('Login URL: $url');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': cleanedPhone, 'password': password}),
      );

      debugPrint('Login status: ${response.statusCode}');
      debugPrint(
        'Login body preview: ${response.body.substring(0, response.body.length > 200 ? 200 : response.body.length)}',
      );

      // Check if the response is HTML (e.g., 502 error page)
      final contentType = response.headers['content-type'] ?? '';
      if (contentType.contains('text/html') ||
          response.body.trim().startsWith('<')) {
        _errorMessage =
            'Server error (${response.statusCode}). Please try again later.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        _errorMessage = 'Invalid server response. Please contact support.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (response.statusCode == 200) {
        // Extract token from top level
        _token = data['token'];

        // Extract farmer object
        final farmer = data['farmer'] as Map<String, dynamic>?;
        if (farmer == null) {
          _errorMessage = 'Invalid response: missing farmer data.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        // Get user details from farmer object
        final userId =
            farmer['id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString();
        final userName = farmer['name']?.toString() ?? 'Farmer';
        final userPhone = farmer['phone']?.toString() ?? cleanedPhone;

        _currentUser = User(
          id: userId,
          name: userName,
          phone: userPhone,
          email: null, // not provided in this response
          region: 'Addis Ababa', // default
          language: 'English', // default
          authorRole: farmer['role'] ?? 'Farmer',
          profileImage: 'https://i.pravatar.cc/300', // default
          registrationDate: DateTime.now(),
        );
        await _saveUserToPrefs(_currentUser!, token: _token);
        await _registerFcmToken();

        _isInitialized = true;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage =
            data['message'] ??
            'Login failed (${response.statusCode}). Please check your credentials.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint('Login error: $e');
      // Provide more specific error messages based on exception type
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused') ||
          e.toString().contains('Failed host lookup')) {
        _errorMessage =
            'Unable to connect to server. Please check your internet connection.';
      } else if (e.toString().contains('TimeoutException')) {
        _errorMessage = 'Connection timeout. Please try again.';
      } else {
        _errorMessage = 'Network error. Please try again.';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String phone,
    String? email,
    required String password,
    required String region,
    required String language,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Phone validation
      final cleanedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (cleanedPhone.length != 10) {
        _errorMessage = 'Phone number must be 10 digits';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      if (!cleanedPhone.startsWith('09') && !cleanedPhone.startsWith('07')) {
        _errorMessage = 'Phone number must start with 09 or 07';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Name validation
      final nameTrimmed = name.trim();
      if (nameTrimmed.isEmpty) {
        _errorMessage = 'Name cannot be empty';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(nameTrimmed)) {
        _errorMessage = 'Name must contain only letters and spaces';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Email validation (only if provided and not empty)
      String? emailToSend;
      if (email != null && email.trim().isNotEmpty) {
        final emailTrimmed = email.trim();
        if (!RegExp(
          r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
        ).hasMatch(emailTrimmed)) {
          _errorMessage = 'Please enter a valid email address';
          _isLoading = false;
          notifyListeners();
          return false;
        }
        emailToSend = emailTrimmed;
      }

      // Validate password length
      if (password.length < 6) {
        _errorMessage = 'Password must be at least 6 characters';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final response = await http.post(
        Uri.parse('$_apiUrl/auth/farmer/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'name': nameTrimmed,
          'phone': cleanedPhone,
          'email': emailToSend,
          'password': password,
          'region': region,
          'language': language,
        }),
      );

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {}

      if (response.statusCode == 200 || response.statusCode == 201) {
        _token = data['token'] ?? data['accessToken'];

        // Handle nested farmer object
        Map<String, dynamic> userData;
        if (data.containsKey('farmer') && data['farmer'] is Map) {
          userData = data['farmer'] as Map<String, dynamic>;
        } else if (data.containsKey('user') && data['user'] is Map) {
          userData = data['user'] as Map<String, dynamic>;
        } else {
          userData = data;
        }

        final userId =
            (userData['farmerId'] ?? userData['id'] ?? userData['userId'])
                ?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString();
        final userName =
            userData['name'] ?? userData['full_name'] ?? nameTrimmed;
        final userPhone = userData['phone'] ?? cleanedPhone;
        final userEmail = userData['email'] ?? emailToSend;
        final userRegion = userData['region'] ?? region;
        final userLanguage = userData['language'] ?? language;
        final userProfileImage =
            userData['profileImage'] ?? 'https://i.pravatar.cc/300';

        _currentUser = User(
          id: userId,
          name: userName,
          phone: userPhone,
          email: userEmail,
          region: userRegion,
          authorRole: 'farmer', // default role
          language: userLanguage,
          profileImage: userProfileImage,
          registrationDate: DateTime.now(),
        );
        await _saveUserToPrefs(_currentUser!, token: _token);
        await _registerFcmToken();

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage =
            data['message'] ?? 'Registration failed. Please try again.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint('Register error: $e');
      _errorMessage = 'Network error. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Helper to register FCM token with backend after authentication
  Future<void> _registerFcmToken() async {
    if (_token == null) return;
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null) {
        final notificationService = NotificationService();
        await notificationService.registerToken(fcmToken, _token!);
        debugPrint('FCM token registered successfully');
      }
    } catch (e) {
      debugPrint('FCM token registration failed: $e');
    }
  }

  // ---------- FETCH PROFILE (GET) ----------
  Future<bool> fetchProfile() async {
    if (_token == null) return false;
    try {
      _isLoading = true;
      notifyListeners();

      final url = Uri.parse('$_apiUrl/farmers/profile');
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $_token',
      };

      debugPrint('GET $url');
      debugPrint('Headers: $headers');

      final response = await http.get(url, headers: headers);

      debugPrint('Fetch profile status: ${response.statusCode}');
      debugPrint('Fetch profile body: ${response.body}');

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        debugPrint('Failed to parse response: $e');
      }

      if (response.statusCode == 200) {
        final userData = data['farmer'] ?? data; // adjust if nested

        if (userData == null) {
          _errorMessage = 'Invalid response: missing farmer data.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        _currentUser = User(
          id: userData['farmerId']?.toString() ?? _currentUser?.id ?? '',
          name: userData['full_name'] ?? _currentUser?.name ?? '',
          phone: userData['phone'] ?? _currentUser?.phone ?? '',
          email: userData['email'] ?? _currentUser?.email,
          region: userData['region'] ?? _currentUser?.region ?? 'Addis Ababa',
          language: userData['language'] ?? _currentUser?.language ?? 'English',
          authorRole: userData['role'],
          profileImage:
              userData['profileImage'] ??
              _currentUser?.profileImage ??
              'https://i.pravatar.cc/300',
          registrationDate: userData['registrationDate'] != null
              ? DateTime.parse(userData['registrationDate'])
              : _currentUser?.registrationDate ?? DateTime.now(),
        );
        await _saveUserToPrefs(_currentUser!, token: _token);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['message'] ?? 'Failed to load profile.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Network error. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ---------- UPDATE PROFILE (PUT) ----------

  Future<bool> updateProfile(User updatedUser) async {
    if (_token == null) {
      _errorMessage = 'Not authenticated';
      return false;
    }

    try {
      _isLoading = true;
      notifyListeners();

      final url = Uri.parse('$_apiUrl/farmers/profile');
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $_token',
      };

      final Map<String, dynamic> body = {
        'full_name': updatedUser.name,
        'region': updatedUser.region,
        'language': updatedUser.language,
      };

      // Only include email if it is not null and not empty
      if (updatedUser.email != null && updatedUser.email!.trim().isNotEmpty) {
        body['email'] = updatedUser.email!.trim();
      }

      debugPrint('PUT $url');
      debugPrint('Headers: $headers');
      debugPrint('Body: ${json.encode(body)}');

      final response = await http.put(
        url,
        headers: headers,
        body: json.encode(body),
      );

      debugPrint('Update profile status: ${response.statusCode}');
      debugPrint('Update profile body: ${response.body}');

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        debugPrint('Failed to parse response: $e');
      }

      if (response.statusCode == 200) {
        _currentUser = updatedUser;
        await _saveUserToPrefs(updatedUser, token: _token);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage =
            data['message'] ?? 'Update failed (${response.statusCode})';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ---------- FORGOT PASSWORD: send OTP ----------
  Future<bool> forgotPassword(String phone) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final cleanedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (cleanedPhone.length != 10) {
        _errorMessage = 'Phone number must be 10 digits';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final response = await http.post(
        Uri.parse('$_apiUrl/auth/farmer/forgot'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': cleanedPhone}),
      );

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        // ignore
      }

      if (response.statusCode == 200) {
        _pendingPhone = cleanedPhone;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['message'] ?? 'Failed to send OTP.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Network error. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ---------- VERIFY OTP AND RESET PASSWORD ----------
  Future<bool> verifyOtpAndReset({
    required String phone,
    required String otp,
    required String newPassword,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final cleanedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');

      final response = await http.post(
        Uri.parse('$_apiUrl/auth/farmer/verify_otp'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'phone': cleanedPhone,
          'otp': otp,
          'newPassword': newPassword,
        }),
      );

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        // ignore
      }

      if (response.statusCode == 200) {
        _pendingPhone = null;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['message'] ?? 'Invalid OTP or reset failed.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Network error. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ---------- LOGOUT ----------
  Future<bool> logout() async {
    try {
      _isLoading = true;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('isLoggedIn');
      await prefs.remove('userId');
      await prefs.remove('userName');
      await prefs.remove('userPhone');
      await prefs.remove('userEmail');
      await prefs.remove('userRegion');
      await prefs.remove('userLanguage');
      await prefs.remove('userProfileImage');
      await prefs.remove('registrationDate');
      await prefs.remove('auth_token'); // unified key

      _currentUser = null;
      _token = null;
      _errorMessage = null;
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ---------- CHANGE PASSWORD ----------
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_token == null) {
      _errorMessage = 'Not authenticated';
      return false;
    }

    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final url = Uri.parse('$_apiUrl/auth/farmer/change');
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: json.encode({
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
      );

      // Try to decode response body (even on error)
      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        debugPrint('Failed to decode JSON: $e');
      }

      // Handle successful response
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Optionally update token if server returns a new one
        if (data['token'] != null) {
          _token = data['token'];
          await _saveUserToPrefs(_currentUser!, token: _token);
        }
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        // Server responded with an error status (4xx, 5xx)
        _errorMessage =
            data['message'] ??
            'Password change failed (${response.statusCode})';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } on http.ClientException catch (e) {
      // No internet, DNS error, refused connection
      debugPrint('ClientException: $e');
      _errorMessage =
          'Cannot connect to server. Check your internet connection.';
    } on FormatException catch (e) {
      // Invalid response format (not JSON)
      debugPrint('FormatException: $e');
      _errorMessage =
          'Server returned an invalid response. Please try again later.';
    } catch (e) {
      // Any other unexpected error
      debugPrint('Unexpected error: $e');
      _errorMessage = 'An unexpected error occurred. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> _saveUserToPrefs(User user, {String? token}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userId', user.id);
    await prefs.setString('userName', user.name);
    await prefs.setString('userPhone', user.phone);
    if (user.email != null) {
      await prefs.setString('userEmail', user.email!);
    }
    await prefs.setString('userRegion', user.region);
    await prefs.setString('userLanguage', user.language);
    if (user.profileImage != null) {
      await prefs.setString('userProfileImage', user.profileImage!);
    }
    await prefs.setString(
      'registrationDate',
      user.registrationDate.toIso8601String(),
    );
    await prefs.setStringList('userFavoriteCrops', user.favoriteCrops);
    if (token != null) {
      await prefs.setString('auth_token', token); // unified key
    }
  }

  // Favorite crops methods
  Future<bool> addFavoriteCrop(String crop) async {
    try {
      if (_currentUser == null) return false;
      _isLoading = true;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 500));
      _currentUser = _currentUser!.addFavoriteCrop(crop);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'userFavoriteCrops',
        _currentUser!.favoriteCrops,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeFavoriteCrop(String crop) async {
    try {
      if (_currentUser == null) return false;
      _isLoading = true;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 500));
      _currentUser = _currentUser!.removeFavoriteCrop(crop);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'userFavoriteCrops',
        _currentUser!.favoriteCrops,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  List<String> get favoriteCrops => _currentUser?.favoriteCrops ?? [];
}
