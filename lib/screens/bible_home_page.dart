// lib/screens/bible_home_page.dart

import 'package:flutter/material.dart';
import 'package:bible_app/screens/bible_reader_screen.dart'; // 새로 만든 성경 읽기 화면을 import 합니다.
import 'package:bible_app/screens/community/community_feed_screen.dart'; // 공동체 피드 화면을 import 합니다.

class BibleHomePage extends StatefulWidget {
  const BibleHomePage({super.key});

  @override
  State<BibleHomePage> createState() => _BibleHomePageState();
}

class _BibleHomePageState extends State<BibleHomePage> {
  int _selectedIndex = 0;

  // 하단 탭바에 표시할 화면 목록
  static final List<Widget> _pages = <Widget>[
    const BibleReaderScreen(),      // 성경 읽기 화면
    const CommunityFeedScreen(),    // 공동체 피드 화면
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.book),
            label: '성경',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: '공동체',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue,
        onTap: _onItemTapped,
      ),
    );
  }
}