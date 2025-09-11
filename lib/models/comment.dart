// lib/models/comment.dart

import 'package:json_annotation/json_annotation.dart';

class Comment {
  final int id;
  final String author;
  final String text;
  final int authorId;
  final DateTime createdAt;

  Comment({
    required this.id,
    required this.author,
    required this.text,
    required this.authorId,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'] as int,
      author: json['author'] as String,
      text: json['text'] as String,
      authorId: json['author_id'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}