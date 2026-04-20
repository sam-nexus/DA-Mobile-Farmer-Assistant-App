import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CommunityService {
  final String baseUrl = dotenv.env['API_BASE_URL'] ?? 'https://daapp-admin.onrender.com';

  // Headers with auth token
  Map<String, String> _authHeaders(String token) => {
        'Authorization': 'Bearer $token',
      };

  // ---------- Feed ----------
  Future<Map<String, dynamic>> getFeed(String token, {int page = 1, int limit = 10}) async {
    final url = Uri.parse('$baseUrl/api/community?page=$page&limit=$limit');
    final response = await http.get(url, headers: _authHeaders(token));
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load feed: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> getMyPosts(String token, int farmerId, {int page = 1, int limit = 10}) async {
  final url = Uri.parse('$baseUrl/api/community/my-posts?page=$page&limit=$limit');
  final response = await http.get(url, headers: _authHeaders(token));
  if (response.statusCode == 200) {
    return json.decode(response.body);
  } else {
    throw Exception('Failed to load my posts: ${response.statusCode}');
  }
}

  // ---------- Single post ----------
  Future<Map<String, dynamic>> getPost(String token, int postId) async {
    final url = Uri.parse('$baseUrl/api/community/$postId');
    final response = await http.get(url, headers: _authHeaders(token));
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else if (response.statusCode == 404) {
      throw Exception('Post not found');
    } else {
      throw Exception('Failed to load post: ${response.statusCode}');
    }
  }

  // ---------- Create post (text only) ----------
  Future<Map<String, dynamic>> createPost(String token, String description) async {
    final url = Uri.parse('$baseUrl/api/community');
    final request = http.MultipartRequest('POST', url);
    request.headers.addAll(_authHeaders(token));
    request.fields['description'] = description;
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to create post');
    }
  }

  // Create post with image
  Future<Map<String, dynamic>> createPostWithImage(String token, String description, File imageFile) async {
    final url = Uri.parse('$baseUrl/api/community');
    final request = http.MultipartRequest('POST', url);
    request.headers.addAll(_authHeaders(token));
    request.fields['description'] = description;
    request.files.add(await http.MultipartFile.fromPath(
      'image',
      imageFile.path,
      contentType: MediaType('image', 'jpeg'),
    ));
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to create post');
    }
  }

  // ---------- Edit post ----------
  // Text only (JSON)
  Future<Map<String, dynamic>> editPostText(String token, int postId, String description) async {
    final url = Uri.parse('$baseUrl/api/community/$postId');
    final response = await http.put(
      url,
      headers: {
        ..._authHeaders(token),
        'Content-Type': 'application/json',
      },
      body: json.encode({'description': description}),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to edit post');
    }
  }

  // Edit post with new image (multipart)
  Future<Map<String, dynamic>> editPostWithImage(String token, int postId, String description, File? imageFile) async {
    final url = Uri.parse('$baseUrl/api/community/$postId');
    final request = http.MultipartRequest('PUT', url);
    request.headers.addAll(_authHeaders(token));
    request.fields['description'] = description;
    if (imageFile != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType('image', 'jpeg'),
      ));
    }
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to edit post');
    }
  }

  // ---------- Delete post ----------
  Future<void> deletePost(String token, int postId) async {
    final url = Uri.parse('$baseUrl/api/community/$postId');
    final response = await http.delete(url, headers: _authHeaders(token));
    if (response.statusCode != 200) {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to delete post');
    }
  }

  // ---------- Like / Unlike ----------
  Future<void> likePost(String token, int postId) async {
    final url = Uri.parse('$baseUrl/api/community/$postId/like');
    final response = await http.post(url, headers: _authHeaders(token));
    if (response.statusCode != 200) {
      throw Exception('Failed to like post');
    }
  }

  Future<void> unlikePost(String token, int postId) async {
    final url = Uri.parse('$baseUrl/api/community/$postId/like');
    final response = await http.delete(url, headers: _authHeaders(token));
    if (response.statusCode != 200) {
      throw Exception('Failed to unlike post');
    }
  }

  // ---------- Report post ----------
  Future<void> reportPost(String token, int postId, String reason) async {
    final url = Uri.parse('$baseUrl/api/community/$postId/report');
    final response = await http.post(
      url,
      headers: {
        ..._authHeaders(token),
        'Content-Type': 'application/json',
      },
      body: json.encode({'reason': reason}),
    );
    if (response.statusCode != 200) {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to report post');
    }
  }

  // ---------- Comments ----------
  Future<Map<String, dynamic>> getComments(String token, int postId, {int page = 1, int limit = 20}) async {
    final url = Uri.parse('$baseUrl/api/community/$postId/comments?page=$page&limit=$limit');
    final response = await http.get(url, headers: _authHeaders(token));
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load comments');
    }
  }

  Future<Map<String, dynamic>> addComment(String token, int postId, String content) async {
    final url = Uri.parse('$baseUrl/api/community/$postId/comments');
    final response = await http.post(
      url,
      headers: {
        ..._authHeaders(token),
        'Content-Type': 'application/json',
      },
      body: json.encode({'content': content}),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to add comment');
    }
  }

  Future<Map<String, dynamic>> editComment(String token, int postId, int commentId, String content) async {
    final url = Uri.parse('$baseUrl/api/community/$postId/comments/$commentId');
    final response = await http.put(
      url,
      headers: {
        ..._authHeaders(token),
        'Content-Type': 'application/json',
      },
      body: json.encode({'content': content}),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to edit comment');
    }
  }

  Future<void> deleteComment(String token, int postId, int commentId) async {
    final url = Uri.parse('$baseUrl/api/community/$postId/comments/$commentId');
    final response = await http.delete(url, headers: _authHeaders(token));
    if (response.statusCode != 200) {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Failed to delete comment');
    }
  }
}