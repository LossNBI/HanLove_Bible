// lib/screens/community/community_feed_screen.dart

import 'package:flutter/material.dart';
import 'package:bible_app/services/post_service.dart';
import 'package:bible_app/screens/community/create_post_screen.dart';
import 'package:bible_app/screens/community/post_detail_screen.dart';
import 'package:bible_app/models/post.dart';
import 'package:bible_app/services/user_service.dart';
import 'package:bible_app/screens/auth_screens.dart';
import 'package:bible_app/screens/community/image_preview_screen.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  final PostService _postService = PostService();
  final UserService _userService = UserService();
  late Future<List<Post>> _postsFuture;

  @override
  void initState() {
    super.initState();
    _postsFuture = _postService.getPosts();
  }

  // 게시물 목록을 새로고침하는 함수
  Future<void> _refreshPosts() async {
    setState(() {
      _postsFuture = _postService.getPosts();
    });
  }

  // 시간을 보기 좋게 표시하는 유틸리티 함수
  String _formatTimeAgo(DateTime createdAt) {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inSeconds < 60) {
      return '방금 전';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}분 전';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}시간 전';
    } else {
      return '${difference.inDays}일 전';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('공동체 피드'),
        actions: [
          IconButton(
            onPressed: () {
              // 게시물 목록을 새로고침합니다.
              _refreshPosts();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Post>>(
        future: _postsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('데이터를 불러오지 못했습니다: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('첫 번째 게시물을 올려보세요!'));
          } else {
            final posts = snapshot.data!;
            return ListView.builder(
              itemCount: posts.length,
              itemBuilder: (context, index) {
                final post = posts[index];
                return _buildPostCard(post);
              },
            );
          }
        },
      ),
      // 게시물 작성 버튼을 추가합니다.
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // 사용자가 로그인되어 있는지 확인
          final user = await _userService.fetchUserInfo();
          if (user == null) {
            // 로그인이 되어 있지 않으면 로그인 화면으로 이동
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('게시물을 작성하려면 로그인해야 합니다.')),
              );
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const LoginScreen(), // AuthScreen 위젯을 사용합니다.
                ),
              );
            }
            return;
          }

          // 로그인 되어 있다면 게시물 작성 화면으로 이동
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreatePostScreen()),
          );
          _refreshPosts();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildPostCard(Post post) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: InkWell(
        onTap: () async {
          // 게시물 상세 화면으로 이동합니다.
          final result = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => PostDetailScreen(post: post),
            ),
          );
          if (result == true) {
            _refreshPosts(); // 게시물 삭제 후 목록을 새로고침합니다.
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  const CircleAvatar(
                    child: Icon(Icons.person),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    post.author, // 닉네임으로 변경
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    _formatTimeAgo(post.createdAt), // 새로 추가된 함수 사용
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
            
            // --- 수정된 부분: 이미지와 동영상 표시 ---
            if (post.images.isNotEmpty)
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Image.network(
                    post.images.first, // 첫 번째 이미지만 썸네일로 표시
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: 250, // 이미지 높이 설정
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return SizedBox(
                        height: 250,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox(
                        height: 250,
                        child: Center(child: Text('이미지를 불러올 수 없습니다.')),
                      );
                    },
                  ),
                  if (post.images.length > 1)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Container(
                        padding: const EdgeInsets.all(4.0),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: Text(
                          '+${post.images.length - 1}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            
            if (post.videos.isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text('[영상] 게시물입니다.', style: TextStyle(color: Colors.blue)),
              ),
            // --- 수정된 부분 끝 ---
            
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(post.caption),
            ),
            const Divider(),
          ],
        ),
      ),
    );
  }
}