// lib/screens/bible_reader_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 다른 화면과 서비스 클래스를 import
import 'package:bible_app/services/user_service.dart';
import 'package:bible_app/screens/auth_screens.dart';
import 'package:bible_app/screens/notice_page.dart';
import 'package:bible_app/screens/user_setting_screen.dart';
import 'package:bible_app/screens/admin_screen.dart';

class BibleReaderScreen extends StatefulWidget {
  const BibleReaderScreen({super.key});
  
  @override
  State<BibleReaderScreen> createState() => _BibleReaderScreenState();
}

class _BibleReaderScreenState extends State<BibleReaderScreen> {
  final List<String> versions = [
    '개역개정',
    '공동번역',
    '새번역',
    '쉬운성경',
    'NIV',
  ];
  final Map<String, String> versionFiles = {
    '개역개정': 'assets/개역개정.json',
    '공동번역': 'assets/공동번역.json',
    '새번역': 'assets/새번역.json',
    '쉬운성경': 'assets/쉬운성경.json',
    'NIV': 'assets/NIV.json',
  };

  String selectedVersion = '개역개정';
  Map<String, dynamic> bibleData = {};
  String? selectedBook;
  int? selectedChapter;
  int? selectedVerse;
  final ItemScrollController itemScrollController = ItemScrollController();
  final UserService _userService = UserService();
  String _userNickname = '사용자';
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    loadBibleData();
  }

  Future<void> _loadUserInfo() async {
    final userInfo = await _userService.fetchUserInfo();
    if (mounted && userInfo != null) {
      setState(() {
        _userNickname = userInfo['nickname'] ?? '사용자';
        _isAdmin = userInfo['is_staff'] ?? false;
      });
    }
  }

  Future<void> loadBibleData({bool keepPosition = false}) async {
    String path = versionFiles[selectedVersion]!;
    String jsonString = await rootBundle.loadString(path);
    Map<String, dynamic> newBibleData = json.decode(jsonString);

    setState(() {
      bibleData = newBibleData;
      if (!keepPosition) {
        selectedBook = null;
        selectedChapter = null;
        selectedVerse = null;
      }
    });

    if (keepPosition && selectedBook != null) {
      if (!bibleData.containsKey(selectedBook)) {
        setState(() {
          selectedBook = null;
          selectedChapter = null;
          selectedVerse = null;
        });
        return;
      }

      if (selectedChapter != null) {
        if (!(bibleData[selectedBook!] as Map).containsKey('${selectedChapter!}')) {
          setState(() {
            selectedChapter = null;
            selectedVerse = null;
          });
        }
      }
    }
  }

  void scrollToSelectedVerse() {
    if (selectedVerse != null) {
      final index = selectedVerse! - 1;

      if (itemScrollController.isAttached) {
        itemScrollController.scrollTo(
          index: index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
          alignment: 0,
        );
      }
    }
  }

  // <i> 태그를 찾아 RichText로 변환하는 함수
  Widget _buildVerseText(String text) {
    if (selectedVersion != 'NIV') {
      return Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          color: Colors.black,
          height: 1.5,
        ),
      );
    }
    
    final RegExp exp = RegExp(r'<i>(.*?)</i>');
    final matches = exp.allMatches(text);
    final List<TextSpan> spans = [];
    int lastMatchEnd = 0;

    for (final match in matches) {
      // 일반 텍스트 추가
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(text: text.substring(lastMatchEnd, match.start)));
      }
      // 기울임체 텍스트 추가 (회색과 괄호로 표시)
      spans.add(
        TextSpan(
          text: '(${match.group(1)})',
          style: const TextStyle(
            color: Colors.grey,
          ),
        ),
      );
      lastMatchEnd = match.end;
    }

    // 마지막 남은 일반 텍스트 추가
    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastMatchEnd)));
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 18,
          color: Colors.black,
          height: 1.5,
        ),
        children: spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (bibleData.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    List<int> chapterList = selectedBook == null
        ? []
        : (bibleData[selectedBook!] as Map<String, dynamic>)
            .keys
            .map((ch) => int.tryParse(ch)!)
            .whereType<int>()
            .toList()
          ..sort();

    List<int> verseList = [];
    if (selectedBook != null && selectedChapter != null) {
      final chapterData = bibleData[selectedBook!]!['${selectedChapter!}'];
      if (chapterData is Map<String, dynamic>) {
        verseList = chapterData.keys.map((v) => int.tryParse(v)!).whereType<int>().toList()..sort();
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('성경 읽기'),
        actions: [
          DropdownButton<String>(
            value: selectedVersion,
            underline: Container(),
            style: const TextStyle(color: Colors.white, fontSize: 16),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
            dropdownColor: Theme.of(context).appBarTheme.backgroundColor,
            items: versions
                .map((v) => DropdownMenuItem(
                    value: v,
                    child: Text(v, style: const TextStyle(color: Colors.black)),
                  ))
                .toList(),
            onChanged: (value) async {
              if (value != null) {
                setState(() => selectedVersion = value);
                await loadBibleData(keepPosition: true);
                if (selectedBook != null && selectedChapter != null && selectedVerse != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    scrollToSelectedVerse();
                  });
                }
              }
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Colors.blue,
              ),
              child: Text(
                '$_userNickname님, 환영합니다!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.book),
              title: const Text('성경 읽기'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.announcement),
              title: const Text('공지사항'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const NoticePage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('사용자 설정'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const UserSettingScreen()),
                ).then((_) => _loadUserInfo());
              },
            ),
            if (_isAdmin)
              ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: const Text('관리자 탭'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AdminScreen()),
                  );
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('로그아웃'),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('auth_token');
                if (mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                    (Route<dynamic> route) => false,
                  );
                }
              },
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    hint: const Text('책 선택'),
                    value: selectedBook,
                    isExpanded: true,
                    items: bibleData.keys.map((book) {
                      return DropdownMenuItem(
                        value: book,
                        child: Text(book),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedBook = value;
                        selectedChapter = null;
                        selectedVerse = null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<int>(
                    hint: const Text('장 선택'),
                    value: selectedChapter,
                    isExpanded: true,
                    items: chapterList.map((ch) {
                      return DropdownMenuItem(
                        value: ch,
                        child: Text('$ch장'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedChapter = value;
                        selectedVerse = null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<int>(
                    hint: const Text('절 선택'),
                    value: selectedVerse,
                    isExpanded: true,
                    items: verseList.map((v) {
                      return DropdownMenuItem(
                        value: v,
                        child: Text('$v절'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (selectedVerse != value) {
                        setState(() {
                          selectedVerse = value;
                        });
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          scrollToSelectedVerse();
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (selectedBook != null && selectedChapter != null)
              Expanded(
                child: ScrollablePositionedList.builder(
                  itemCount: verseList.length,
                  itemScrollController: itemScrollController,
                  initialScrollIndex: selectedVerse != null ? selectedVerse! - 1 : 0,
                  itemBuilder: (context, index) {
                    int verseNum = verseList[index];
                    final dynamic verseData = bibleData[selectedBook!]!['${selectedChapter!}']!['$verseNum'];
                    
                    String verseText;
                    String? footnoteText;

                    if (verseData is Map) {
                      verseText = verseData['text'] as String;
                      footnoteText = verseData['footnote'] as String;
                    } else {
                      verseText = verseData as String;
                    }

                    bool isSelected = selectedVerse == verseNum;
                    
                    return Material(
                      color: isSelected ? Colors.yellow.withOpacity(0.3) : Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          setState(() => selectedVerse = verseNum);
                          scrollToSelectedVerse();
                        },
                        onLongPress: () {
                          final String verseToCopy = (verseData is Map) ? verseData['text'] : verseData;
                          final copyText = '$selectedBook $selectedChapter장 $verseNum절\n$verseToCopy';
                          Clipboard.setData(ClipboardData(text: copyText));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('성경 구절이 복사되었습니다.'),
                              duration: Duration(milliseconds: 1500),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                          // 여기서 Row를 Column으로 변경하여 레이아웃을 수정합니다.
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$verseNum절 ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildVerseText(verseText),
                                  ),
                                ],
                              ),
                              // 주석이 있는 경우에만 주석을 별도의 줄에 표시합니다.
                              if (footnoteText != null && footnoteText.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    '※ $footnoteText',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}