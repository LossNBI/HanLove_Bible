import 'package:flutter/material.dart';
import 'package:bible_app/screens/auth_check_screen.dart';

void main() {
  runApp(const BibleApp());
}

class BibleApp extends StatelessWidget {
  const BibleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: '성경 읽기',
      // 앱이 시작될 때 AuthCheckScreen을 호출하여 로그인 상태를 확인합니다.
      home: AuthCheckScreen(),
    );
  }
}