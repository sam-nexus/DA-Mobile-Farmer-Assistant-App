import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/user.dart';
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
            profileImage: userImage ?? 'https://i.pravatar.cc/300',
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

  // ---------- LOGIN (FIXED) ----------
  Future<bool> login(String phone, String password) async {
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
        Uri.parse('$_apiUrl/auth/farmer/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': cleanedPhone, 'password': password}),
      );

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        // ignore
      }

      if (response.statusCode == 200) {
        // Extract token
        _token = data['token'] ?? data['accessToken'];

        // Build user object from response
        _currentUser = User(
          id: data['farmerId']?.toString() ??
              DateTime.now().millisecondsSinceEpoch.toString(),
          name: data['full_name'] ?? 'Farmer',
          phone: cleanedPhone,
          email: data['email'],
          region: data['region'] ?? 'Addis Ababa',
          language: data['language'] ?? 'English',
          profileImage: data['profileImage'] ?? 'https://i.pravatar.cc/300',
          registrationDate: data['registrationDate'] != null
              ? DateTime.parse(data['registrationDate'])
              : DateTime.now(),
        );
        await _saveUserToPrefs(_currentUser!, token: _token);

        // Register FCM token after successful login
        await _registerFcmToken();

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage =
            data['message'] ?? 'Login failed. Please check your credentials.';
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

  // ---------- REGISTER (UPDATED with region and language) ----------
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

      final cleanedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (cleanedPhone.length != 10) {
        _errorMessage = 'Phone number must be 10 digits';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final response = await http.post(
        Uri.parse('$_apiUrl/auth/farmer/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'name': name,
          'phone': cleanedPhone,
          'email': email?.isEmpty ?? true ? null : email,
          'password': password,
          'region': region,
          'language': language,
        }),
      );

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (e) {
        // ignore
      }

      if (response.statusCode == 201) {
        _token = data['token'] ?? data['accessToken'];

        _currentUser = User(
          id: data['farmerId']?.toString() ??
              DateTime.now().millisecondsSinceEpoch.toString(),
          name: name,
          phone: cleanedPhone,
          email: email,
          region: region,
          language: language,
          profileImage: data['profileImage'] ?? 'https://i.pravatar.cc/300',
          registrationDate: DateTime.now(),
        );
        await _saveUserToPrefs(_currentUser!, token: _token);
        
        // Register FCM token after successful registration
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
        final userData = data['user'] ?? data; // adjust if nested
        _currentUser = User(
          id: userData['farmerId']?.toString() ?? _currentUser?.id ?? '',
          name: userData['full_name'] ?? _currentUser?.name ?? '',
          phone: userData['phone'] ?? _currentUser?.phone ?? '',
          email: userData['email'] ?? _currentUser?.email,
          region: userData['region'] ?? _currentUser?.region ?? 'Addis Ababa',
          language: userData['language'] ?? _currentUser?.language ?? 'English',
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
      _errorMessage = data['message'] ?? 'Update failed (${response.statusCode})';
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

      final response = await http.put(
        Uri.parse('$_apiUrl/auth/farmer/change-password'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: json.encode({
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        if (data['token'] != null) {
          _token = data['token'];
          await _saveUserToPrefs(_currentUser!, token: _token);
        }
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['message'] ?? 'Password change failed.';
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