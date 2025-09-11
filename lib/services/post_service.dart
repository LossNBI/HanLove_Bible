// lib/services/post_service.dart

import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';
import 'package:bible_app/models/comment.dart';
import 'package:bible_app/models/post.dart';

class PostService {
  static const String _baseUrl = 'https://Jisung.pythonanywhere.com/api/posts/';
  static const String _commentBaseUrl = 'https://Jisung.pythonanywhere.com/api/posts/comments/'; // <-- 댓글 전용 URL을 추가합니다.

  // 모든 게시물 가져오기
  Future<List<Post>> getPosts() async {
    final response = await http.get(Uri.parse(_baseUrl));

    debugPrint('게시물 목록 요청 URL: $_baseUrl');
    debugPrint('응답 상태 코드: ${response.statusCode}');
    final rawResponse = utf8.decode(response.bodyBytes);
    debugPrint('서버에서 받은 원본 응답 본문: $rawResponse');

    if (response.statusCode == 200) {
      final List<dynamic> postsJson = json.decode(utf8.decode(response.bodyBytes));
 
      return postsJson.map((json) => Post.fromJson(json)).toList();

    } else {
      throw Exception('게시물을 불러오는 데 실패했습니다.');
    }
  }

  // 새로운 게시물 추가 (imageFile 또는 videoFile을 받도록 수정)
  Future<void> addPost({required int authorId, String? caption, List<File>? files,}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      throw Exception('로그인 토큰이 없습니다. 로그인 후 다시 시도해주세요.');
    }

    var request = http.MultipartRequest('POST', Uri.parse(_baseUrl));
    request.headers['Authorization'] = 'Token $token';
    request.fields['caption'] = caption ?? '';
    request.fields['author'] = authorId.toString();

    // 파일 리스트를 순회하며 요청에 추가합니다.
    if (files != null) {
      for (var file in files) {
        // 파일 타입에 따라 필드 이름과 MIME 타입을 다르게 지정할 수 있습니다.
        // 여기서는 파일 이름의 확장자를 기반으로 타입을 결정합니다.
        final fileExtension = file.path.split('.').last.toLowerCase();
        String fieldName = 'image';
        String mimeType = 'image/jpeg';

        if (['jpg', 'jpeg', 'png', 'gif'].contains(fileExtension)) {
          fieldName = 'image';
          mimeType = 'image/$fileExtension';
        } else if (['mp4', 'mov', 'avi'].contains(fileExtension)) {
          fieldName = 'video';
          mimeType = 'video/$fileExtension';
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            fieldName,
            file.path,
            contentType: MediaType(mimeType.split('/')[0], mimeType.split('/')[1]),
          ),
        );
      }
    }

    try {
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      debugPrint('게시물 업로드 요청 URL: ${_baseUrl}');
      debugPrint('응답 상태 코드: ${response.statusCode}');
      debugPrint('응답 본문: $responseBody');

      if (response.statusCode == 201) {
        debugPrint('게시물 업로드 성공!');
      } else {
        throw Exception('게시물 업로드 실패: $responseBody');
      }
    } catch (e) {
      debugPrint('네트워크 요청 중 오류 발생: $e');
      throw Exception('게시물 업로드 중 네트워크 오류가 발생했습니다.');
    }
  }

  // 게시물 삭제
  Future<void> deletePost(int postId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      throw Exception('로그인 토큰이 없습니다.');
    }

    final url = '$_baseUrl$postId/';
  
    debugPrint('게시물 삭제 요청 URL: $url');

    final response = await http.delete(
      Uri.parse('$_baseUrl$postId/'),
      headers: {
        'Authorization': 'Token $token',
      },
    );

    debugPrint('게시물 삭제 응답 상태 코드: ${response.statusCode}');
    debugPrint('게시물 삭제 응답 본문: ${response.body}');

    if (response.statusCode != 204) {
      throw Exception('게시물 삭제 실패');
    }
  }

  // 댓글 추가 (수정된 코드)
  Future<Comment> addComment(int postId, String commentText) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      throw Exception('로그인 토큰이 없습니다. 로그인 후 다시 시도해주세요.');
    }

    final url = '$_baseUrl$postId/comments/'; // <-- URL 수정
    final body = jsonEncode({'text': commentText});
    
    debugPrint('댓글 추가 요청 URL: $url');
    debugPrint('요청 본문: $body');
    
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: body,
    );

    debugPrint('응답 상태 코드: ${response.statusCode}');
    debugPrint('응답 본문: ${response.body}');

    if (response.statusCode == 201) {
      return Comment.fromJson(json.decode(utf8.decode(response.bodyBytes)));
    } else {
      throw Exception('댓글 추가 실패: ${response.body}');
    }
  }
  
  // 댓글을 수정합니다.
  Future<void> updateComment(int postId, int commentId, String newText) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      throw Exception('로그인 토큰이 없습니다. 로그인 후 다시 시도해주세요.');
    }

    final url = '$_commentBaseUrl$commentId/'; // <-- URL 수정
    final body = jsonEncode({'text': newText});
    
    debugPrint('댓글 수정 요청 URL: $url');
    debugPrint('요청 본문: $body');

    final response = await http.put(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: body,
    );

    debugPrint('응답 상태 코드: ${response.statusCode}');
    debugPrint('응답 본문: ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('댓글 수정 실패: ${response.body}');
    }
  }

  // 댓글을 삭제합니다.
  Future<void> deleteComment(int postId, int commentId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      throw Exception('로그인 토큰이 없습니다. 로그인 후 다시 시도해주세요.');
    }

    final url = '$_commentBaseUrl$commentId/'; // <-- URL 수정

    debugPrint('댓글 삭제 요청 URL: $url');

    final response = await http.delete(
      Uri.parse(url),
      headers: {
        'Authorization': 'Token $token',
      },
    );

    debugPrint('응답 상태 코드: ${response.statusCode}');

    if (response.statusCode != 204) {
      throw Exception('댓글 삭제 실패: ${response.statusCode}');
    }
  }
}