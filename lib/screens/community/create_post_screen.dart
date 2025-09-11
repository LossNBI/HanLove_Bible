// lib/screens/community/create_post_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:bible_app/services/post_service.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:bible_app/models/post.dart';

class CreatePostScreen extends StatefulWidget {
  final Post? post;

  const CreatePostScreen({super.key, this.post});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  
  // 파일 저장을 위한 변수를 List<File>로 변경합니다.
  final List<File> _selectedFiles = [];
  bool _isUploading = false;
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    if (widget.post != null) {
      _captionController.text = widget.post!.caption;
      // 수정 모드에서는 파일 처리가 복잡해지므로, 현재 코드에서는
      // 새 파일 업로드만 지원하도록 하고 기존 파일은 URL로 표시하는 것이 좋습니다.
      // 이 예시에서는 수정 모드 시 기존 파일을 표시하는 로직은 생략합니다.
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  // 여러 이미지 선택 함수
  Future<void> _pickImages() async {
    final List<XFile> pickedFiles = await _picker.pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() {
        _selectedFiles.clear(); // 기존 파일 리스트 초기화
        for (var pickedFile in pickedFiles) {
          _selectedFiles.add(File(pickedFile.path));
        }
      });
      _videoController?.dispose();
      _videoController = null;
    }
  }

  // 단일 비디오 선택 함수 (기존과 동일)
  Future<void> _pickVideo() async {
    final XFile? pickedFile = await _picker.pickVideo(source: ImageSource.gallery);
    if (pickedFile != null) {
      final File localFile = File(pickedFile.path);
      setState(() {
        _selectedFiles.clear(); // 이미지 리스트 초기화
        _selectedFiles.add(localFile);
      });
      _videoController = VideoPlayerController.file(localFile)
        ..initialize().then((_) {
          setState(() {});
          _videoController?.play();
        });
    }
  }

  // 기존 파일 선택 로직 삭제 (URL로 파일 불러오는 것은 복잡하므로, 새 게시물 생성에 집중)
  // _pickImage() 및 _pickVideo() 로직을 위의 _pickImages()와 _pickVideo()로 대체합니다.

  Future<void> _savePost() async {
    if (_captionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('내용을 입력해주세요.')),
      );
      return;
    }
    
    // 새 게시물 생성일 때만 파일 유효성 검사
    if (widget.post == null && _selectedFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('사진 또는 영상을 선택해주세요.')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      if (widget.post == null) {
        // 새 게시물 생성
        await _createPost();
      } else {
        // 기존 게시물 수정 (여기서는 캡션만 수정하도록 단순화)
        await _updatePost();
      }
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('게시물이 성공적으로 저장되었습니다.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 실패: $e')),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  Future<void> _createPost() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('userId');
    if (userId == null) {
      throw Exception('사용자 정보를 찾을 수 없습니다.');
    }
    
    // PostService의 addPost 함수에 여러 파일을 전달합니다.
    await PostService().addPost(
      authorId: userId,
      caption: _captionController.text,
      files: _selectedFiles,
    );
  }

  Future<void> _updatePost() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null) {
      throw Exception('로그인이 필요합니다.');
    }

    final Map<String, dynamic> requestBody = {
      'caption': _captionController.text,
      // 파일 수정은 복잡하므로, 여기서는 캡션만 수정하도록 합니다.
    };

    final response = await http.put(
      Uri.parse('https://Jisung.pythonanywhere.com/api/posts/${widget.post!.id}/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(requestBody),
    );

    if (response.statusCode != 200) {
      throw Exception('게시물 수정 실패: ${response.statusCode}, ${response.body}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.post == null ? '새 게시물' : '게시물 수정'),
        actions: [
          IconButton(
            onPressed: _isUploading ? null : _savePost,
            icon: _isUploading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Icon(Icons.check),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.post != null) ...[
              // 수정 모드에서는 파일 관련 필드를 숨기거나,
              // 파일 자체를 수정할 수 있는 로직은 별도로 구현해야 합니다.
              // 여기서는 캡션만 수정 가능하도록 단순화했습니다.
              Text(
                '수정 모드에서는 캡션만 수정할 수 있습니다.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
            ] else ...[
              // 새 게시물 생성 모드일 때만 미디어 선택 버튼 표시
              ElevatedButton(
                onPressed: _isUploading ? null : () {
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text('미디어 선택'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.photo_library),
                              title: const Text('여러 사진 선택'), // 텍스트 변경
                              onTap: () {
                                Navigator.of(context).pop();
                                _pickImages(); // 여러 이미지 선택 함수 호출
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.video_camera_back),
                              title: const Text('영상 선택'),
                              onTap: () {
                                Navigator.of(context).pop();
                                _pickVideo();
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                child: const Text('사진 / 영상 선택'),
              ),
              const SizedBox(height: 16),

              // 선택된 미디어 미리보기
              if (_selectedFiles.isNotEmpty)
                Column(
                  children: _selectedFiles.map((file) {
                    if (_videoController != null && _videoController!.value.isInitialized) {
                      return AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: VideoPlayer(_videoController!),
                      );
                    } else if (file.path.endsWith('.mp4') || file.path.endsWith('.mov')) {
                      return const Icon(Icons.video_file, size: 100);
                    } else {
                      return Image.file(file, fit: BoxFit.cover);
                    }
                  }).toList(),
                )
              else if (_selectedFiles.isNotEmpty)
                const CircularProgressIndicator(),

              const SizedBox(height: 16),
            ],
            
            // 게시물 내용 입력 필드
            TextField(
              controller: _captionController,
              decoration: const InputDecoration(
                hintText: '무슨 생각을 하고 계신가요?',
                border: OutlineInputBorder(),
              ),
              maxLines: 5,
            ),
          ],
        ),
      ),
    );
  }
}