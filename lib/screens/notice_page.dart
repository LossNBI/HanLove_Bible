// lib/screens/notice_page.dart

import 'package:flutter/material.dart';
import 'package:bible_app/services/notice_service.dart';
import 'package:bible_app/services/user_service.dart';

class NoticePage extends StatefulWidget {
  const NoticePage({super.key});

  @override
  State<NoticePage> createState() => _NoticePageState();
}

class _NoticePageState extends State<NoticePage> {
  final NoticeService _noticeService = NoticeService();
  final UserService _userService = UserService();
  late Future<List<Map<String, dynamic>>?> _noticesFuture;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _fetchNotices();
    _checkAdminStatus();
  }

  void _fetchNotices() {
    setState(() {
      _noticesFuture = _noticeService.fetchNotices();
    });
  }

  Future<void> _checkAdminStatus() async {
    final userInfo = await _userService.fetchUserInfo();
    if (userInfo != null && userInfo['is_staff'] == true) {
      setState(() {
        _isAdmin = true;
      });
    }
  }

  void _showAddNoticeDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('새 공지사항 작성'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: '제목'),
                ),
                TextField(
                  controller: contentController,
                  decoration: const InputDecoration(labelText: '내용'),
                  maxLines: 5,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () async {
                final success = await _noticeService.createNotice(
                  titleController.text,
                  contentController.text,
                );
                if (!mounted) return;
                Navigator.of(context).pop();
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('공지사항이 성공적으로 추가되었습니다.')),
                  );
                  _fetchNotices();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('공지사항 추가에 실패했습니다.')),
                  );
                }
              },
              child: const Text('추가'),
            ),
          ],
        );
      },
    );
  }

  // 삭제 확인 대화 상자를 띄우고, 사용자가 확인하면 삭제를 진행하는 함수
  void _confirmAndDelete(int id) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text("공지사항 삭제"),
          content: const Text("정말 이 공지사항을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다."),
          actions: [
            TextButton(
              child: const Text("취소"),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // 대화 상자 닫기
              },
            ),
            TextButton(
              child: const Text("삭제"),
              onPressed: () async {
                // '삭제' 버튼을 누르면 대화 상자를 먼저 닫고 삭제 로직 실행
                Navigator.of(dialogContext).pop();

                final success = await _noticeService.deleteNotice(id);
                if (!mounted) return;

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('공지사항이 삭제되었습니다.')),
                  );
                  _fetchNotices();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('공지사항 삭제에 실패했습니다.')),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('공지사항'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>?>(
        future: _noticesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError || snapshot.data == null) {
            return const Center(child: Text('공지사항을 불러오는 데 실패했습니다.'));
          } else if (snapshot.data!.isEmpty) {
            return const Center(child: Text('등록된 공지사항이 없습니다.'));
          } else {
            final notices = snapshot.data!;
            return ListView.builder(
              itemCount: notices.length,
              itemBuilder: (context, index) {
                final notice = notices[index];
                return ListTile(
                  title: Text(notice['title']),
                  subtitle: Text(
                    notice['content'],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: _isAdmin
                      ? IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            _confirmAndDelete(notice['id']);
                          })
                      : null,
                  onTap: () {
                    // 공지사항 상세 보기
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(notice['title']),
                        content: SingleChildScrollView(
                          child: Text(notice['content']),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('닫기'),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          }
        },
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
              onPressed: _showAddNoticeDialog,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
