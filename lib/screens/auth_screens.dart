// lib/screens/auth_screens.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bible_app/services/user_service.dart'; // UserService를 사용하기 위해 import
import 'package:bible_app/screens/bible_home_page.dart'; // 로그인 성공 후 이동할 화면 import

// -------------------------------------------------------------------
// 로그인 화면
// -------------------------------------------------------------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final UserService _userService = UserService();
  bool _autoLogin = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAutoLoginSetting();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadAutoLoginSetting() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _autoLogin = prefs.getBool('auto_login') ?? true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('로그인')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: '아이디'),
            ),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: '비밀번호'),
              obscureText: true,
            ),
            const SizedBox(height: 10),
            if(_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Checkbox(
                  value: _autoLogin,
                  onChanged: (bool? value) {
                    setState(() {
                      _autoLogin = value ?? false;
                    });
                  },
                ),
                const Text('자동 로그인'),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () async {
                setState(() {
                  _errorMessage = null;
                });

                final result = await _userService.loginUser(
                  _usernameController.text,
                  _passwordController.text,
                );

                if (!mounted) return;

                if (result != null) {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('auto_login', _autoLogin);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const BibleHomePage()),
                  );
                } else {
                  setState(() {
                    _errorMessage = '로그인 실패! 아이디 또는 비밀번호를 확인하세요.';
                  });
                }
              },
              child: const Text('로그인'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                );
              },
              child: const Text('회원가입'),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------
// 회원가입 화면
// -------------------------------------------------------------------

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();
  final UserService _userService = UserService();
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('회원가입')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: '아이디'),
            ),
            TextField(
              controller: _nicknameController,
              decoration: const InputDecoration(labelText: '닉네임 (다른 사용자에게 보여집니다)'),
            ),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: '비밀번호'),
              obscureText: true,
            ),
            const SizedBox(height: 20),

            if(_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () async {
                setState(() {
                  _errorMessage = null;
                });

                bool success = await _userService.registerUser(
                  _usernameController.text,
                  _passwordController.text,
                  _nicknameController.text,
                );
                if (!mounted) return;
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('회원가입 성공! 로그인해주세요.')),
                  );
                  Navigator.of(context).pop();
                } else {
                  setState(() {
                    _errorMessage = '회원가입 실패! 이미 존재하는 아이디일 수 있습니다.';
                  });
                }
              },
              child: const Text('회원가입'),
            ),
          ],
        ),
      ),
    );
  }
}