// lib/services/user_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bible_app/config.dart';
import 'package:flutter/foundation.dart';

class UserService {
  final String _usersBaseUrl = '${baseUrl}api/users';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // 회원가입 함수
  Future<bool> registerUser(
      String username, String password, String nickname) async {
    final url = Uri.parse('$_usersBaseUrl/register/');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(
            {'username': username, 'password': password, 'nickname': nickname}),
      );
      return response.statusCode == 201;
    } catch (e) {
      print("회원가입 실패: $e");
      return false;
    }
  }

  // 로그인 함수
  Future<Map<String, dynamic>?> loginUser(
      String username, String password) async {
    final url = Uri.parse('$_usersBaseUrl/login/');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'username': username, 'password': password}),
      );

      debugPrint('로그인 응답 상태 코드: ${response.statusCode}');
      debugPrint('로그인 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['token']);

        final userInfo = await fetchUserInfo();
        if (userInfo != null && userInfo['id'] != null) {
          await prefs.setInt('userId', userInfo['id']);
        }

        return data;
      }
      print("로그인 실패: ${response.statusCode}, ${response.body}");
      return null;
    } catch (e) {
      print("로그인 에러: $e");
      return null;
    }
  }

  // 사용자 정보 가져오기 (본인)
  // is_staff 정보를 명시적으로 확인하도록 로직을 변경합니다.
  Future<Map<String, dynamic>?> fetchUserInfo() async {
    final url = Uri.parse('$_usersBaseUrl/me/');
    final token = await _getToken();
    if (token == null) {
      debugPrint('토큰이 없습니다.');
      return null;
    }

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      debugPrint('fetchUserInfo 응답 상태 코드: ${response.statusCode}');
      debugPrint('fetchUserInfo 응답 본문: ${utf8.decode(response.bodyBytes)}');

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        // is_staff 필드가 있는지 확인하고 반환
        if (data.containsKey('is_staff')) {
          return data;
        } else {
          // is_staff 필드가 없으면 null 반환하거나, 기본값 설정
          debugPrint('응답에 is_staff 필드가 없습니다.');
          return data; // is_staff 필드가 없어도 일단 데이터는 반환
        }
      }
      return null;
    } catch (e) {
      print("사용자 정보 가져오기 에러: $e");
      return null;
    }
  }

  // 전체 사용자 목록 가져오기 (관리자용)
  Future<List<Map<String, dynamic>>?> fetchUsers() async {
    final url = Uri.parse('$_usersBaseUrl/list/');
    final token = await _getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(
            json.decode(utf8.decode(response.bodyBytes)));
      }
      return null;
    } catch (e) {
      print("사용자 목록 가져오기 에러: $e");
      return null;
    }
  }

  // 사용자 정보 수정
  Future<bool> updateUser(int id,
      {String? nickname, String? newPassword}) async {
    final url = Uri.parse('$_usersBaseUrl/$id/update/');
    final token = await _getToken();
    if (token == null) return false;

    final Map<String, dynamic> data = {};
    if (nickname != null) data['nickname'] = nickname;
    if (newPassword != null) data['password'] = newPassword;

    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode(data),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("사용자 정보 업데이트 에러: $e");
      return false;
    }
  }

  // 특정 사용자 삭제 (관리자용)
  Future<bool> deleteUser(int id) async {
    final url = Uri.parse('$_usersBaseUrl/$id/delete/');
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.delete(
        url,
        headers: {
          'Authorization': 'Token $token',
        },
      );
      return response.statusCode == 204;
    } catch (e) {
      print("사용자 삭제 에러: $e");
      return false;
    }
  }

  // 본인 계정 삭제
  Future<bool> deleteSelf() async {
    final url = Uri.parse('$_usersBaseUrl/me/delete/');
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.delete(
        url,
        headers: {
          'Authorization': 'Token $token',
        },
      );
      return response.statusCode == 204;
    } catch (e) {
      print("계정 삭제 에러: $e");
      return false;
    }
  }

  // 관리자 권한 부여
  Future<bool> makeUserAdmin(int id) async {
    final url = Uri.parse('$_usersBaseUrl/manage/$id/');
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'is_staff': true}),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("관리자 권한 부여 에러: $e");
      return false;
    }
  }

  // 관리자 권한 해제
  Future<bool> removeUserAdmin(int id) async {
    final url = Uri.parse('$_usersBaseUrl/manage/$id/');
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'is_staff': false}),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("관리자 권한 해제 에러: $e");
      return false;
    }
  }
}
