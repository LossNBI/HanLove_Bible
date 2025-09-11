// lib/models/post.dart

import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';
import 'comment.dart';

// part 'post.g.dart'; // 이 라인은 제거된 상태로 유지합니다.

class Post {
  final int id;
  final String author;
  final int authorId;
  final String caption;
  final List<String> images;
  final List<String> videos;
  final DateTime createdAt;
  final List<Comment> comments;

  Post({
    required this.id,
    required this.author,
    required this.authorId,
    required this.caption,
    required this.images,
    required this.videos,
    required this.createdAt,
    required this.comments,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    // 기존에 수정한 fromJson 코드를 그대로 유지합니다.
    final List<dynamic> imagesJson = json['images'] as List;
    final List<String> images = imagesJson
        .map((e) => e['image'] as String)
        .toList();

    final List<dynamic> videosJson = json['videos'] as List;
    final List<String> videos = videosJson
        .map((e) => e['video'] as String)
        .toList();

    return Post(
      id: json['id'] as int,
      author: json['author'] as String,
      authorId: json['author_id'] as int,
      caption: json['caption'] as String,
      images: images,
      videos: videos,
      createdAt: DateTime.parse(json['created_at'] as String),
      comments: (json['comments'] as List)
          .map((e) => Comment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  // 이 부분을 새로 추가하거나 수정하세요.
  Map<String, dynamic> toJson() {
    return {
      'author_id': authorId,
      'caption': caption,
      'images': images.map((url) => {'image': url}).toList(),
      'videos': videos.map((url) => {'video': url}).toList(),
    };
  }
}