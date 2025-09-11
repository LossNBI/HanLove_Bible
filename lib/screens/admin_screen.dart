// lib/screens/admin_screen.dart

import 'package:flutter/material.dart';
import 'package:bible_app/services/user_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final UserService _userService = UserService();
  late Future<List<Map<String, dynamic>>?> _usersFuture;
  final TextEditingController _deleteConfirmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  @override
  void dispose() {
    _deleteConfirmController.dispose();
    super.dispose();
  }

  void _fetchUsers() {
    setState(() {
      _usersFuture = _userService.fetchUsers();
    });
  }

  void _showDeleteConfirmationDialog(int userId, String username) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('사용자 삭제'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('정말로 사용자 "$username"을(를) 삭제하시겠습니까?'),
              const SizedBox(height: 10),
              const Text('삭제를 진행하려면 아래 입력란에 "삭제"를 정확히 입력하세요.'),
              TextField(
                controller: _deleteConfirmController,
                decoration: const InputDecoration(labelText: '삭제'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteConfirmController.clear();
              },
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_deleteConfirmController.text == '삭제') {
                  final success = await _userService.deleteUser(userId);
                  if (!mounted) return;
                  Navigator.of(context).pop();
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('"$username" 사용자가 삭제되었습니다.')),
                    );
                    _fetchUsers();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('사용자 삭제에 실패했습니다.')),
                    );
                  }
                  _deleteConfirmController.clear();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('입력이 올바르지 않습니다.')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('삭제', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showPasswordDialog(int userId) async {
    final TextEditingController passwordController = TextEditingController();
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('새 비밀번호 설정'),
          content: TextField(
            controller: passwordController,
            decoration: const InputDecoration(labelText: '새 비밀번호'),
            obscureText: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPassword = passwordController.text;
                if (newPassword.isNotEmpty) {
                  final success = await _userService.updateUser(userId, newPassword: newPassword);
                  if (!mounted) return;
                  Navigator.of(context).pop();
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('비밀번호가 성공적으로 변경되었습니다.')),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('비밀번호 변경에 실패했습니다.')),
                    );
                  }
                }
              },
              child: const Text('변경'),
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
        title: const Text('관리자 탭'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>?>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError || snapshot.data == null) {
            return const Center(child: Text('사용자 정보를 불러오는 데 실패했습니다.'));
          } else {
            final users = snapshot.data!;
            return ListView.builder(
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];
                return ListTile(
                  title: Text(user['nickname'] ?? user['username']),
                  subtitle: Text(
                    'ID: ${user['id']} | 아이디: ${user['username']} | 관리자: ${user['is_staff'] ? '예' : '아니오'}'
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.vpn_key, color: Colors.orange),
                        tooltip: '비밀번호 변경',
                        onPressed: () => _showPasswordDialog(user['id']),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        tooltip: '사용자 삭제',
                        onPressed: () => _showDeleteConfirmationDialog(user['id'], user['username']),
                      ),
                      // 관리자 상태에 따라 아이콘을 올바르게 표시하도록 조건문 수정
                      if (user['is_staff']) // 사용자가 관리자일 때
                        IconButton(
                          icon: const Icon(Icons.person_remove, color: Colors.red),
                          tooltip: '관리자 해임',
                          onPressed: () async {
                            final success = await _userService.removeUserAdmin(user['id']);
                            if (mounted) {
                              if (success) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('${user['username']}을(를) 관리자에서 해임했습니다.')),
                                );
                                _fetchUsers();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('관리자 해임에 실패했습니다.')),
                                );
                              }
                            }
                          },
                        )
                      else // 사용자가 관리자가 아닐 때
                        IconButton(
                          icon: const Icon(Icons.person_add, color: Colors.green),
                          tooltip: '관리자 임명',
                          onPressed: () async {
                            final success = await _userService.makeUserAdmin(user['id']);
                            if (mounted) {
                              if (success) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('${user['username']}을(를) 관리자로 임명했습니다.')),
                                );
                                _fetchUsers();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('관리자 임명에 실패했습니다.')),
                                );
                              }
                            }
                          },
                        ),
                    ],
                  ),
                );
              },
            );
          }
        },
      ),
    );
  }
}
