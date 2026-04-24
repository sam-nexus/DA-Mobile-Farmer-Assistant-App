import 'package:flutter/foundation.dart';
import 'dart:convert';

@immutable
class User {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String region;
  final String language;
  final String authorRole;
  final String? profileImage;
  final DateTime registrationDate;
  final List<String> favoriteCrops;

  const User({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.region,
    required this.language,
    required this.authorRole,
    this.profileImage,
    required this.registrationDate,
    this.favoriteCrops = const ['Maize', 'Wheat', 'Teff'],
  });

  // Copy with method for updating user
  User copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? region,
    String? language,
    String? profileImage,
    DateTime? registrationDate,
    List<String>? favoriteCrops,
    String? authorRole,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      region: region ?? this.region,
      language: language ?? this.language,
      authorRole: authorRole ?? this.authorRole,
      profileImage: profileImage ?? this.profileImage,
      registrationDate: registrationDate ?? this.registrationDate,
      favoriteCrops: favoriteCrops ?? this.favoriteCrops,
    );
  }

  // Convert to map for serialization (SharedPreferences/JSON)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'region': region,
      'language': language,
      'author_role': authorRole,
      'profileImage': profileImage,
      'registrationDate': registrationDate.toIso8601String(),
      'favoriteCrops': favoriteCrops,
    };
  }

  // Create from map for deserialization
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      email: map['email'] as String?,
      region: map['region'] as String,
      language: map['language'] as String,
      authorRole: map['author_role'] as String,
      profileImage: map['profileImage'] as String?,
      registrationDate: DateTime.parse(map['registrationDate'] as String),
      favoriteCrops: List<String>.from(map['favoriteCrops'] as List? ?? ['Maize', 'Wheat', 'Teff']),
    );
  }

  // Convert to JSON string
  String toJson() {
    return toMap().toString();
  }

  // Create from JSON string
  factory User.fromJson(String jsonString) {
    final Map<String, dynamic> map = Map<String, dynamic>.from(jsonDecode(jsonString));
    return User.fromMap(map);
  }

  // Get localized crop names based on user's language
  List<String> getLocalizedFavoriteCrops(String currentLanguage) {
    if (currentLanguage == 'አማርኛ') {
      return favoriteCrops.map((crop) {
        switch (crop.toLowerCase()) {
          case 'maize':
            return 'ገብስ';
          case 'wheat':
            return 'ስንዴ';
          case 'teff':
            return 'ጤፍ';
          default:
            return crop;
        }
      }).toList();
    } else if (currentLanguage == 'Afaan Oromoo') {
      return favoriteCrops.map((crop) {
        switch (crop.toLowerCase()) {
          case 'maize':
            return 'Booqqee';
          case 'wheat':
            return 'Qamadiin';
          case 'teff':
            return 'Xaafii';
          default:
            return crop;
        }
      }).toList();
    }
    return favoriteCrops;
  }

  // Add a crop to favorites
  User addFavoriteCrop(String crop) {
    if (favoriteCrops.contains(crop)) return this;
    
    final newCrops = List<String>.from(favoriteCrops)..add(crop);
    return copyWith(favoriteCrops: newCrops);
  }

  // Remove a crop from favorites
  User removeFavoriteCrop(String crop) {
    if (!favoriteCrops.contains(crop)) return this;
    
    final newCrops = List<String>.from(favoriteCrops)..remove(crop);
    return copyWith(favoriteCrops: newCrops);
  }

  // Check if a crop is in favorites
  bool hasFavoriteCrop(String crop) {
    return favoriteCrops.contains(crop);
  }

  // Get user initials for avatar
  String get initials {
    final nameParts = name.split(' ');
    if (nameParts.length >= 2) {
      return '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase();
    } else if (name.isNotEmpty) {
      return name.substring(0, 1).toUpperCase();
    }
    return '?';
  }

  // Get formatted registration date
  String get formattedRegistrationDate {
    final now = DateTime.now();
    final difference = now.difference(registrationDate);
    
    if (difference.inDays < 1) {
      return 'Today';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    }
  }

  // Get localized user info for display
  Map<String, String> getLocalizedInfo(String currentLanguage) {
    final regionMap = {
      'Addis Ababa': {'am': 'አዲስ አበባ', 'om': 'Finfinnee'},
      'Oromia': {'am': 'ኦሮሚያ', 'om': 'Oromiyaa'},
      'Amhara': {'am': 'አማራ', 'om': 'Amarra'},
      'Tigray': {'am': 'ትግራይ', 'om': 'Tigraay'},
      'SNNPR': {'am': 'ደቡብ ህዝቦች', 'om': 'Baha Naannoo Oromiyaa'},
      'Afar': {'am': 'አፋር', 'om': 'Affaar'},
      'Somali': {'am': 'ሶማሌ', 'om': 'Somaalee'},
    };

    String localizedRegion = region;
    if (regionMap.containsKey(region)) {
      if (currentLanguage == 'አማርኛ') {
        localizedRegion = regionMap[region]!['am']!;
      } else if (currentLanguage == 'Afaan Oromoo') {
        localizedRegion = regionMap[region]!['om']!;
      }
    }

    return {
      'name': name,
      'phone': phone,
      'email': email ?? 'Not provided',
      'region': localizedRegion,
      'language': currentLanguage,
      'author_role': authorRole,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
  
    return other is User &&
        other.id == id &&
        other.name == name &&
        other.phone == phone &&
        other.email == email &&
        other.region == region &&
        other.language == language &&
        other.profileImage == profileImage &&
        other.registrationDate == registrationDate &&
        listEquals(other.favoriteCrops, favoriteCrops);
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        phone.hashCode ^
        email.hashCode ^
        region.hashCode ^
        language.hashCode ^
        profileImage.hashCode ^
        registrationDate.hashCode ^
        favoriteCrops.hashCode ^
        authorRole.hashCode;
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, phone: $phone, email: $email, region: $region, language: $language, authorRole: $authorRole, registrationDate: $registrationDate, favoriteCrops: $favoriteCrops)';
  }
}

// Helper function for JSON decoding (add import for dart:convert)
