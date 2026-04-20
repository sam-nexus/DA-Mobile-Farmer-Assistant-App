import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class NotificationService {
  final String baseUrl;

  NotificationService()
      : baseUrl = _normalizeBaseUrl(dotenv.env['API_BASE_URL'] ?? 'https://daapp-admin.onrender.com');

  static String _normalizeBaseUrl(String url) {
    // Ensure the URL ends with /api
    if (url.endsWith('/api')) return url;
    if (url.endsWith('/')) return '${url}api';
    return '$url/api';
  }

  // Register FCM token with the backend
  Future<bool> registerToken(String token, String authToken) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/notifications/farmer/register-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'token': token}),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error registering token: $e');
      return false;
    }
  }

  // Fetch all notifications for the farmer
  Future<List<Map<String, dynamic>>> fetchNotifications(String authToken) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notifications/farmer/list'),
        headers: {'Authorization': 'Bearer $authToken'},
      );
      print('📡 Notifications API status: ${response.statusCode}');
      print('📡 Notifications API body: ${response.body}');
      
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        // Expected structure: {"success":true,"data":{"notifications":[...]}}
        if (decoded is Map && decoded.containsKey('data')) {
          final data = decoded['data'];
          if (data is Map && data.containsKey('notifications')) {
            final notifications = data['notifications'];
            if (notifications is List) {
              return notifications.cast<Map<String, dynamic>>();
            }
          }
        }
        print('⚠️ Unexpected response format: ${decoded.runtimeType}');
        return [];
      }
      return [];
    } catch (e) {
      print('❌ Error fetching notifications: $e');
      return [];
    }
  }

  // Get unread count
  Future<int> getUnreadCount(String authToken) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notifications/farmer/unread-count'),
        headers: {'Authorization': 'Bearer $authToken'},
      );
      print('📡 Unread count status: ${response.statusCode}');
      print('📡 Unread count body: ${response.body}');
      
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        // Expected: {"success":true,"data":{"unreadCount":7}}
        if (decoded is Map && decoded.containsKey('data')) {
          final data = decoded['data'];
          if (data is Map && data.containsKey('unreadCount')) {
            return data['unreadCount'] as int;
          }
        }
        // Fallback for other shapes
        if (decoded is Map) {
          return decoded['count'] ?? decoded['unreadCount'] ?? 0;
        }
        if (decoded is int) return decoded;
      }
      return 0;
    } catch (e) {
      print('❌ Error fetching unread count: $e');
      return 0;
    }
  }

  // Mark a single notification as read
  Future<bool> markAsRead(String notificationId, String authToken) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/notifications/farmer/read/$notificationId'),
        headers: {'Authorization': 'Bearer $authToken'},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error marking as read: $e');
      return false;
    }
  }
}