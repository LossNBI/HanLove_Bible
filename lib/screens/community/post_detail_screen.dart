// lib/screens/community/post_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:bible_app/services/post_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:bible_app/screens/community/create_post_screen.dart';
import 'package:bible_app/models/post.dart';
import 'package:bible_app/models/comment.dart';
import 'package:bible_app/screens/community/image_preview_screen.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

// 사용자 서비스 import 추가
import 'package:bible_app/services/user_service.dart';

class PostDetailScreen extends StatefulWidget {
  final Post post;

  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  final PostService _postService = PostService(); // PostService 인스턴스 사용
  final UserService _userService = UserService(); // UserService 인스턴스 추가
  final String _baseUrl = 'https://Jisung.pythonanywhere.com/api/posts/';
  late Future<List<Comment>> _commentsFuture;
  late Post _currentPost;

  int? _currentUserId;
  bool _isAdmin = false; // 관리자 여부 상태 변수 추가

  @override
  void initState() {
    super.initState();
    _currentPost = widget.post;
    _loadCurrentUserId();
    _checkAdminStatus(); // 관리자 상태 확인 함수 호출 추가
    _commentsFuture = _fetchComments();
  }

  Future<void> _loadCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentUserId = prefs.getInt('userId');
    });
  }

  // 관리자 권한을 확인하는 함수
  Future<void> _checkAdminStatus() async {
    try {
      final userInfo = await _userService.fetchUserInfo();
      if (userInfo != null && userInfo['is_staff'] == true) {
        setState(() {
          _isAdmin = true;
        });
      }
    } catch (e) {
      debugPrint('관리자 상태 확인 실패: $e');
    }
  }

  Future<Post> _fetchPostDetails(int postId) async {
    final response = await http.get(Uri.parse('$_baseUrl$postId/'));
    if (response.statusCode == 200) {
      final data = json.decode(utf8.decode(response.bodyBytes));
      return Post.fromJson(data);
    } else {
      throw Exception('게시물 상세 정보 불러오기 실패');
    }
  }

  Future<void> _refreshPostAndComments() async {
    try {
      final updatedPost = await _fetchPostDetails(widget.post.id);
      setState(() {
        _currentPost = updatedPost;
        _commentsFuture = _fetchComments();
      });
    } catch (e) {
      debugPrint('게시물 및 댓글 새로고침 실패: $e');
    }
  }

  Future<List<Comment>> _fetchComments() async {
    try {
      final response =
          await http.get(Uri.parse('$_baseUrl${widget.post.id}/comments/'));

      debugPrint('요청 URL: $_baseUrl${widget.post.id}/comments/');
      debugPrint('응답 상태 코드: ${response.statusCode}');
      debugPrint('응답 본문: ${utf8.decode(response.bodyBytes)}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        return data.map((json) => Comment.fromJson(json)).toList();
      } else {
        throw Exception('댓글 불러오기 실패: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('네트워크 오류: $e');
    }
  }

  Future<void> _addComment() async {
    final commentText = _commentController.text.trim();
    if (commentText.isEmpty) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('로그인이 필요합니다.')),
        );
      }
      return;
    }

    try {
      await _postService.addComment(widget.post.id, commentText);
      _commentController.clear();
      _refreshComments();
    } catch (e) {
      debugPrint('댓글 추가 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('댓글을 추가하는 데 실패했습니다.')),
        );
      }
    }
  }

  Future<void> _editComment(int commentId, String currentText) async {
    final newTextController = TextEditingController(text: currentText);
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('댓글 수정'),
        content: TextField(
          controller: newTextController,
          decoration: const InputDecoration(hintText: '새 댓글을 입력하세요'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () async {
              if (newTextController.text.trim().isEmpty) return;
              try {
                await _postService.updateComment(
                    widget.post.id, commentId, newTextController.text);
                if (mounted) {
                  Navigator.pop(context);
                  _refreshComments();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('댓글 수정 실패: $e')),
                  );
                }
              }
            },
            child: const Text('수정'),
          ),
        ],
      ),
    );
  }

  // 댓글 삭제 로직에 확인 대화 상자 추가
  Future<void> _confirmAndDeleteComment(int commentId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('댓글 삭제'),
        content: const Text('정말로 이 댓글을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // 대화 상자 닫기
              try {
                await _postService.deleteComment(widget.post.id, commentId);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('댓글이 삭제되었습니다.')),
                  );
                }
                _refreshComments();
              } catch (e) {
                debugPrint('댓글 삭제 오류: $e');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('댓글 삭제 실패: $e')),
                  );
                }
              }
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  // 게시물 삭제 로직에 확인 대화 상자 추가
  Future<void> _confirmAndDeletePost() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('게시물 삭제'),
        content: const Text('정말로 이 게시물을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // 대화 상자 닫기
              try {
                await _postService.deletePost(widget.post.id);
                if (mounted) {
                  Navigator.pop(context, true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('게시물이 성공적으로 삭제되었습니다.')),
                  );
                }
              } catch (e) {
                debugPrint('게시물 삭제 오류: $e');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('게시물 삭제에 실패했습니다.')),
                  );
                }
              }
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  void _refreshComments() {
    setState(() {
      _commentsFuture = _fetchComments();
    });
  }

  @override
  Widget build(BuildContext context) {
    // 게시물 수정/삭제 권한: 작성자이거나 관리자일 경우
    final bool canEditPost =
        _currentUserId != null && _currentPost.authorId == _currentUserId;
    final bool canDeletePost = canEditPost || _isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('게시물 상세'),
        actions: [
          if (canEditPost || canDeletePost) // 게시물 수정은 작성자만, 삭제는 작성자 또는 관리자만
            PopupMenuButton<String>(
              onSelected: (String value) async {
                if (value == 'edit') {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          CreatePostScreen(post: _currentPost),
                    ),
                  );
                  if (result == true) {
                    _refreshPostAndComments();
                  }
                } else if (value == 'delete') {
                  _confirmAndDeletePost(); // 삭제 확인 함수 호출
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                if (canEditPost) // 게시물 수정은 작성자만 가능
                  const PopupMenuItem<String>(
                    value: 'edit',
                    child: Text('수정'),
                  ),
                if (canDeletePost) // 게시물 삭제는 작성자 또는 관리자 가능
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Text('삭제'),
                  ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentPost.author,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '작성자: ${_currentPost.author}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _currentPost.caption,
                      style: const TextStyle(fontSize: 16),
                    ),
                    if (_currentPost.images.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _currentPost.images.map((imageUrl) {
                            return Padding(
                              padding:
                                  const EdgeInsets.only(right: 8.0, top: 16.0),
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => ImagePreviewScreen(
                                        imageUrl: imageUrl,
                                        heroTag: 'postImage${_currentPost.id}',
                                      ),
                                    ),
                                  );
                                },
                                child: Hero(
                                  tag: 'postImage${_currentPost.id}',
                                  child: Image.network(
                                    imageUrl,
                                    width: 200,
                                    height: 200,
                                    fit: BoxFit.cover,
                                    loadingBuilder:
                                        (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return SizedBox(
                                        width: 200,
                                        height: 200,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            value: loadingProgress
                                                        .expectedTotalBytes !=
                                                    null
                                                ? loadingProgress
                                                        .cumulativeBytesLoaded /
                                                    loadingProgress
                                                        .expectedTotalBytes!
                                                : null,
                                          ),
                                        ),
                                      );
                                    },
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const SizedBox(
                                      width: 200,
                                      height: 200,
                                      child: Center(child: Icon(Icons.error)),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    if (_currentPost.videos.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: Column(
                          children: _currentPost.videos.map((videoUrl) {
                            return _buildVideoPlayer(videoUrl);
                          }).toList(),
                        ),
                      ),
                    const Divider(height: 32),
                    const Text(
                      '댓글',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<List<Comment>>(
                      future: _commentsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          debugPrint('댓글 FutureBuilder 오류: ${snapshot.error}');
                          return Center(
                            child: Text('댓글을 불러오는 데 실패했습니다: ${snapshot.error}'),
                          );
                        }
                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return const Center(
                            child: Text('첫 댓글을 작성해 주세요.'),
                          );
                        }
                        final comments = snapshot.data!;
                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: comments.length,
                          itemBuilder: (context, index) {
                            final comment = comments[index];
                            // 댓글 수정/삭제 권한: 작성자이거나 관리자일 경우
                            final bool canEditComment =
                                _currentUserId != null &&
                                    comment.authorId == _currentUserId;
                            final bool canDeleteComment =
                                canEditComment || _isAdmin;

                            return ListTile(
                              leading: const Icon(Icons.person),
                              title: Text(comment.author),
                              subtitle: Text(comment.text),
                              trailing: (canEditComment || canDeleteComment)
                                  ? PopupMenuButton<String>(
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          _editComment(
                                              comment.id, comment.text);
                                        } else if (value == 'delete') {
                                          _confirmAndDeleteComment(
                                              comment.id); // 삭제 확인 함수 호출
                                        }
                                      },
                                      itemBuilder: (context) => [
                                        if (canEditComment) // 댓글 수정은 작성자만 가능
                                          const PopupMenuItem(
                                            value: 'edit',
                                            child: Text('수정'),
                                          ),
                                        if (canDeleteComment) // 댓글 삭제는 작성자 또는 관리자 가능
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('삭제'),
                                          ),
                                      ],
                                    )
                                  : null,
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: '댓글을 입력하세요...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20.0),
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16.0),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _addComment,
                  color: Colors.blue,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 비디오 플레이어 위젯을 생성하는 함수
Widget _buildVideoPlayer(String videoUrl) {
  final videoPlayerController =
      VideoPlayerController.networkUrl(Uri.parse(videoUrl));
  final chewieController = ChewieController(
    videoPlayerController: videoPlayerController,
    autoInitialize: true,
    looping: false,
    autoPlay: false,
  );

  return Padding(
    padding: const EdgeInsets.only(bottom: 8.0),
    child: Chewie(controller: chewieController),
  );
}
