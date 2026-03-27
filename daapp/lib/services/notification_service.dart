import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class NotificationService {
  final String _baseUrl = dotenv.env['API_BASE_URL'] ?? 'https://daapp-admin.onrender.com';
  String get _apiUrl => '$_baseUrl/api';

  /// Register the FCM token with the backend
  Future<bool> registerToken(String token, String authToken) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiUrl/notifications/farmer/register-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: json.encode({'token': token}),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  /// Fetch all notifications for the farmer
  Future<List<Map<String, dynamic>>> fetchNotifications(String authToken) async {
    try {
      final response = await http.get(
        Uri.parse('$_apiUrl/notifications/farmer/list'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Assume the response is a list of notifications
        // or an object with a 'notifications' field
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data.containsKey('notifications')) {
          return List<Map<String, dynamic>>.from(data['notifications']);
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Get unread count
  Future<int> getUnreadCount(String authToken) async {
    try {
      final response = await http.get(
        Uri.parse('$_apiUrl/notifications/farmer/unread-count'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['count'] ?? 0;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  /// Mark a notification as read
  Future<bool> markAsRead(String notificationId, String authToken) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiUrl/notifications/farmer/read/$notificationId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}