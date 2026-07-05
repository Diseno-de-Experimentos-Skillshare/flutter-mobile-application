import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:firebase_performance/firebase_performance.dart';
import 'chat/chat_service.dart';
import '../../../../services/analytics.dart';
import '../../../../core/services/remote_config_service.dart';

import '../../../core/constants/api_constants.dart';

/// Service class to handle all operations related to study groups.
class GroupService {
  // ==============================
  // CRUD Operations for Groups
  // ==============================

  /// Create a new study group.
  static Future<Map<String, dynamic>?> createGroup({
    required String name,
    required String token,
    String? description,
    String? coverImage,
    int? subjectId,
  }) async {
    try {
      final body = <String, dynamic>{
        'name': name,
        'description': description ?? '',
      };

      if (coverImage != null && coverImage.isNotEmpty) body['coverImage'] = coverImage;
      if (subjectId != null) body['subjectId'] = subjectId;

      final response = await http.post(
        Uri.parse(ApiConstants.studyGroupBase),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to create group: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating group: $e');
      return null;
    }
  }

  /// Update an existing study group.
  static Future<bool> updateGroup({
    required int groupId,
    required String token,
    String? name,
    String? description,
    String? coverImage,
    int? subjectId,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (description != null) body['description'] = description;
      if (coverImage != null) body['coverImage'] = coverImage;
      if (subjectId != null) body['subjectId'] = subjectId;

      final response = await http.put(
        Uri.parse(ApiConstants.studyGroupById(groupId)),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Error updating group: $e');
      return false;
    }
  }

  /// Delete a study group.
  static Future<bool> deleteGroup(int groupId, String token) async {
    try {
      final response = await http.delete(
        Uri.parse(ApiConstants.studyGroupById(groupId)),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Error deleting group: $e');
      return false;
    }
  }

  // ==============================
  // Group Membership Operations
  // ==============================

  /// Join a study group.
  static Future<bool> joinGroup(int groupId, String token, {String source = 'direct'}) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.joinGroup(groupId)),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      
      final bool success = response.statusCode == 200 || response.statusCode == 201;
      
      if (success) {
        // Log group_join event
        await Analytics.logGroupJoin(groupId: groupId, source: source);

        // Log funnel_step (step 3)
        await Analytics.logFunnelStep(
          step: 'union_grupo',
          stepNumber: 3,
          extraInfo: 'source_$source',
        );

        // If chat_welcome_enabled is true, send the welcome message
        final bool chatWelcomeEnabled = RemoteConfigService.showChatWelcome;
        if (chatWelcomeEnabled) {
          final welcomeSent = await ChatService.sendMessage(
            groupId: groupId,
            token: token,
            messageType: 'text',
            content: '¡Hola a todos! Me he unido al grupo. ¡Listo para aprender! 📚👋',
          );
          
          if (welcomeSent != null) {
            // Log message_sent event
            await Analytics.logMessageSent(groupId: groupId, messageType: 'icebreaker');
          }
        }
      }
      
      return success;
    } catch (e) {
      print('Error joining group: $e');
      return false;
    }
  }

  /// Leave a study group.
  static Future<bool> leaveGroup(int groupId, String token) async {
    try {
      final response = await http.delete(
        Uri.parse(ApiConstants.leaveGroup(groupId)),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error leaving group: $e');
      return false;
    }
  }

  /// Get members of a specific group.
  static Future<List<Map<String, dynamic>>> getGroupMembers(
      int groupId,
      String token,
      ) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.groupMembers(groupId)),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        throw Exception('Failed to load group members: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching group members: $e');
      return [];
    }
  }

  // Instance methods for DI/Mocking
  Future<List<Map<String, dynamic>>> getUserGroupsInstance(int userId, String token) =>
      getUserGroups(userId, token);

  Future<List<Map<String, dynamic>>> getFeaturedGroupsInstance(int userId, String token) =>
      getFeaturedGroups(userId, token);

  Future<List<Map<String, dynamic>>> getAllGroupsInstance(String token) =>
      getAllGroups(token);

  Future<List<Map<String, dynamic>>> getAllSubjectsInstance(String token) =>
      getAllSubjects(token);

  Future<List<Map<String, dynamic>>> getOnboardingRecommendationsInstance(String token) =>
      getOnboardingRecommendations(token);

  Future<List<Map<String, dynamic>>> getHomeRecommendationsInstance(String token) =>
      getHomeRecommendations(token);

  /// Get home recommendations.
  static Future<List<Map<String, dynamic>>> getHomeRecommendations(String token) async {
    final String urlString = '${ApiConstants.baseUrl}/recommendations';
    final metric = FirebasePerformance.instance.newHttpMetric(urlString, HttpMethod.Get);
    await metric.start();
    try {
      final response = await http.get(
        Uri.parse(urlString),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      metric.httpResponseCode = response.statusCode;
      metric.responsePayloadSize = response.bodyBytes.length;

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        throw Exception('Failed to load home recommendations: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching home recommendations: $e');
      return [];
    } finally {
      await metric.stop();
    }
  }

  /// Get onboarding recommendations.
  static Future<List<Map<String, dynamic>>> getOnboardingRecommendations(String token) async {
    final String urlString = '${ApiConstants.baseUrl}/groups/recommended';
    final metric = FirebasePerformance.instance.newHttpMetric(urlString, HttpMethod.Get);
    await metric.start();
    try {
      final response = await http.get(
        Uri.parse(urlString),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      metric.httpResponseCode = response.statusCode;
      metric.responsePayloadSize = response.bodyBytes.length;

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        throw Exception('Failed to load onboarding recommendations: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching onboarding recommendations: $e');
      return [];
    } finally {
      await metric.stop();
    }
  }

  // ==============================
  // Group Retrieval Operations
  // ==============================

  /// Get detailed information about a group.
  static Future<Map<String, dynamic>?> getGroupById(
      int groupId,
      int userId,
      String token,
      ) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.studyGroupById(groupId, userId: userId)),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 404) {
        throw Exception('Group not found');
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed');
      } else {
        throw Exception('Failed to load group: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching group by ID: $e');
      return null;
    }
  }

  /// Get all groups for a user.
  static Future<List<Map<String, dynamic>>> getUserGroups(int userId, String token) async {
    final String urlString = ApiConstants.studyGroupsByUserId(userId);
    final metric = FirebasePerformance.instance.newHttpMetric(urlString, HttpMethod.Get);
    await metric.start();
    try {
      final response = await http.get(
        Uri.parse(urlString),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      metric.httpResponseCode = response.statusCode;
      metric.responsePayloadSize = response.bodyBytes.length;

      if (response.statusCode == 200) {
        final data = List<Map<String, dynamic>>.from(json.decode(response.body));

        // Ensure memberCount is integer
        for (var group in data) {
          if (group['memberCount'] is String) {
            group['memberCount'] = int.tryParse(group['memberCount']) ?? 0;
          } else if (group['memberCount'] is double) {
            group['memberCount'] = (group['memberCount'] as double).toInt();
          }
        }

        return data;
      } else {
        throw Exception('Failed to load user groups: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching user groups: $e');
      return [];
    } finally {
      await metric.stop();
    }
  }

  /// Get featured groups for a user.
  static Future<List<Map<String, dynamic>>> getFeaturedGroups(int userId, String token) async {
    final String urlString = '${ApiConstants.studyGroupBase}/featured?userId=$userId';
    final metric = FirebasePerformance.instance.newHttpMetric(urlString, HttpMethod.Get);
    await metric.start();
    try {
      final response = await http.get(
        Uri.parse(urlString),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      metric.httpResponseCode = response.statusCode;
      metric.responsePayloadSize = response.bodyBytes.length;

      if (response.statusCode == 200) {
        final data = List<Map<String, dynamic>>.from(json.decode(response.body));

        // Ensure memberCount is integer
        for (var group in data) {
          if (group['memberCount'] is String) {
            group['memberCount'] = int.tryParse(group['memberCount']) ?? 0;
          } else if (group['memberCount'] is double) {
            group['memberCount'] = (group['memberCount'] as double).toInt();
          }
        }

        return data;
      } else {
        throw Exception('Failed to load featured groups: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching featured groups: $e');
      return [];
    } finally {
      await metric.stop();
    }
  }

  /// Get all groups.
  static Future<List<Map<String, dynamic>>> getAllGroups(String token) async {
    final String urlString = ApiConstants.studyGroupBase;
    final metric = FirebasePerformance.instance.newHttpMetric(urlString, HttpMethod.Get);
    await metric.start();
    try {
      final response = await http.get(
        Uri.parse(urlString),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      metric.httpResponseCode = response.statusCode;
      metric.responsePayloadSize = response.bodyBytes.length;

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        throw Exception('Failed to load all groups: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching all groups: $e');
      return [];
    } finally {
      await metric.stop();
    }
  }

  // ==============================
  // Subject Retrieval Operations
  // ==============================

  /// Get popular subjects.
  static Future<List<Map<String, dynamic>>> getPopularSubjects(String token) async {
    final String urlString = '${ApiConstants.subjectBase}/popular';
    final metric = FirebasePerformance.instance.newHttpMetric(urlString, HttpMethod.Get);
    await metric.start();
    try {
      final response = await http.get(
        Uri.parse(urlString),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      metric.httpResponseCode = response.statusCode;
      metric.responsePayloadSize = response.bodyBytes.length;

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      }
      throw Exception('Failed to load popular subjects');
    } finally {
      await metric.stop();
    }
  }

  /// Get all subjects.
  static Future<List<Map<String, dynamic>>> getAllSubjects(String token) async {
    final String urlString = ApiConstants.subjectBase;
    final metric = FirebasePerformance.instance.newHttpMetric(urlString, HttpMethod.Get);
    await metric.start();
    try {
      final response = await http.get(
        Uri.parse(urlString),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      metric.httpResponseCode = response.statusCode;
      metric.responsePayloadSize = response.bodyBytes.length;

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      } else {
        throw Exception('Failed to load subjects: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching subjects: $e');
      return [];
    } finally {
      await metric.stop();
    }
  }
}
