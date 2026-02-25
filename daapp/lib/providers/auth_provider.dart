import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:farmer_assistant/models/user.dart';

class AuthProvider with ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isInitialized = false;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isInitialized => _isInitialized;

  // Initialize auth provider - loads saved user data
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
      
      // Simulate API delay
      await Future.delayed(const Duration(seconds: 2));
      
      // Validate credentials
      if (phone.isEmpty || password.isEmpty) {
        _errorMessage = _getLocalizedErrorMessage('fields_required');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      // Remove any non-digit characters
      final cleanedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
      
      if (cleanedPhone.length != 10) {
        _errorMessage = _getLocalizedErrorMessage('phone_10_digits');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      if (password.length < 6) {
        _errorMessage = _getLocalizedErrorMessage('password_6_chars');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      // For demo - hardcoded test user
      if (cleanedPhone == '0912345678' && password == '123456') {
        // Simulate successful login
        _currentUser = User(
          id: '1',
          name: 'John Farmer',
          phone: cleanedPhone,
          email: 'john@example.com',
          region: 'Addis Ababa',
          language: 'English',
          profileImage: 'https://i.pravatar.cc/300',
          registrationDate: DateTime.now(),
        );
        
        // Save to SharedPreferences
        await _saveUserToPrefs(_currentUser!);
        
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        // For demo - create new user if doesn't exist
        _currentUser = User(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: 'Demo User',
          phone: cleanedPhone,
          email: 'user@example.com',
          region: 'Addis Ababa',
          language: 'English',
          profileImage: 'https://i.pravatar.cc/300',
          registrationDate: DateTime.now(),
        );
        
        // Save to SharedPreferences
        await _saveUserToPrefs(_currentUser!);
        
        _isLoading = false;
        notifyListeners();
        return true;
      }
      
    } catch (e) {
      _errorMessage = _getLocalizedErrorMessage('login_failed');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(User user, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
      
      // Simulate API delay
      await Future.delayed(const Duration(seconds: 2));
      
      // Validate input
      if (user.name.isEmpty) {
        _errorMessage = _getLocalizedErrorMessage('name_required');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      if (user.phone.isEmpty) {
        _errorMessage = _getLocalizedErrorMessage('phone_required');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      // Clean phone number
      final cleanedPhone = user.phone.replaceAll(RegExp(r'[^\d]'), '');
      
      if (cleanedPhone.length != 10) {
        _errorMessage = _getLocalizedErrorMessage('phone_10_digits');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      if (password.length < 6) {
        _errorMessage = _getLocalizedErrorMessage('password_6_chars');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      // Update user with cleaned phone
      final updatedUser = User(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: user.name,
        phone: cleanedPhone,
        email: user.email,
        region: user.region,
        language: user.language,
        profileImage: user.profileImage,
        registrationDate: DateTime.now(),
      );
      
      // Simulate registration
      _currentUser = updatedUser;
      
      // Save to SharedPreferences
      await _saveUserToPrefs(updatedUser);
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _getLocalizedErrorMessage('registration_failed');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> logout() async {
    try {
      _isLoading = true;
      notifyListeners();
      
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Clear SharedPreferences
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
      
      _currentUser = null;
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

  Future<bool> updateProfile(User updatedUser) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      await Future.delayed(const Duration(seconds: 1));
      
      // Validate phone number if changed
      if (updatedUser.phone != _currentUser?.phone) {
        final cleanedPhone = updatedUser.phone.replaceAll(RegExp(r'[^\d]'), '');
        if (cleanedPhone.length != 10) {
          _errorMessage = _getLocalizedErrorMessage('phone_10_digits');
          _isLoading = false;
          notifyListeners();
          return false;
        }
        updatedUser = updatedUser.copyWith(phone: cleanedPhone);
      }
      
      _currentUser = updatedUser;
      
      // Update SharedPreferences
      await _saveUserToPrefs(updatedUser);
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _getLocalizedErrorMessage('update_failed');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

// Update the _saveUserToPrefs method in AuthProvider:

Future<void> _saveUserToPrefs(User user) async {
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
  
  await prefs.setString('registrationDate', user.registrationDate.toIso8601String());
  await prefs.setStringList('userFavoriteCrops', user.favoriteCrops);
}

// Update the initialize method to load favorite crops:

// Add methods to update favorite crops in AuthProvider:

Future<bool> addFavoriteCrop(String crop) async {
  try {
    if (_currentUser == null) return false;
    
    _isLoading = true;
    notifyListeners();
    
    await Future.delayed(const Duration(milliseconds: 500));
    
    _currentUser = _currentUser!.addFavoriteCrop(crop);
    
    // Update SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('userFavoriteCrops', _currentUser!.favoriteCrops);
    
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
    
    // Update SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('userFavoriteCrops', _currentUser!.favoriteCrops);
    
    _isLoading = false;
    notifyListeners();
    return true;
  } catch (e) {
    _isLoading = false;
    notifyListeners();
    return false;
  }
}

// Add getter for favorite crops
List<String> get favoriteCrops => _currentUser?.favoriteCrops ?? [];
  // Get localized error messages
  String _getLocalizedErrorMessage(String key) {
    // Since AuthProvider doesn't have direct access to LanguageProvider,
    // we'll return English messages by default
    // The actual language will be handled by the UI screens
    final errorMessages = {
      'fields_required': 'Phone and password are required',
      'phone_10_digits': 'Phone number must be 10 digits',
      'password_6_chars': 'Password must be at least 6 characters',
      'login_failed': 'Login failed. Please check your credentials',
      'name_required': 'Name is required',
      'phone_required': 'Phone number is required',
      'registration_failed': 'Registration failed. Please try again',
      'update_failed': 'Update failed. Please try again',
    };
    
    return errorMessages[key] ?? 'An error occurred';
  }
}