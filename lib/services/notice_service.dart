// lib/services/notice_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bible_app/config.dart';

class NoticeService {
  final String _noticesBaseUrl = '${baseUrl}api/notices';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // 모든 공지사항 가져오기
  Future<List<Map<String, dynamic>>?> fetchNotices() async {
    final url = Uri.parse('$_noticesBaseUrl/list/');
    final token = await _getToken();
    if (token == null) {
      print('토큰 없음, 공지사항을 불러올 수 없습니다.');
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

      // HTTP 상태 코드 확인을 위한 print
      print('공지사항 요청 URL: $url');
      print('공지사항 요청 상태 코드: ${response.statusCode}');
      print('공지사항 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(
            json.decode(utf8.decode(response.bodyBytes)));
      }
      return null;
    } catch (e) {
      print("공지사항 목록 가져오기 에러: $e");
      return null;
    }
  }

  // 공지사항 추가 (관리자용)
  Future<bool> createNotice(String title, String content) async {
    final url = Uri.parse('$_noticesBaseUrl/create/');
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'title': title, 'content': content}),
      );
      return response.statusCode == 201;
    } catch (e) {
      print("공지사항 생성 에러: $e");
      return false;
    }
  }

  // 공지사항 삭제 (관리자용)
  Future<bool> deleteNotice(int id) async {
    final url = Uri.parse('$_noticesBaseUrl/$id/');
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
      print("공지사항 삭제 에러: $e");
      return false;
    }
  }
}
