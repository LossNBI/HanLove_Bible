// bible_app/lib/screens/community/image_preview_screen.dart

import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class ImagePreviewScreen extends StatelessWidget {
  final String imageUrl;
  final String heroTag; // Hero 애니메이션을 위한 태그

  const ImagePreviewScreen({
    super.key,
    required this.imageUrl,
    required this.heroTag,
  });

  Future<void> _saveImage(BuildContext context) async {
    // 저장 권한 요청
    if (Theme.of(context).platform == TargetPlatform.android) {
      // Android 33 이상은 photos 권한으로 대체
      var status = await Permission.photos.request();
      if (!status.isGranted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('이미지를 저장하려면 사진 접근 권한이 필요합니다.')),
          );
        }
        return;
      }
    } else if (Theme.of(context).platform == TargetPlatform.iOS) {
      var status = await Permission.photos.request();
      if (!status.isGranted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('이미지를 저장하려면 사진 접근 권한이 필요합니다.')),
          );
        }
        return;
      }
    }

    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        // image_gallery_saver_plus는 Uint8List를 바로 받을 수 있습니다.
        final result = await ImageGallerySaverPlus.saveImage( // 수정: 클래스 이름 변경
          response.bodyBytes,
          quality: 100,
          name: "bible_app_image_${DateTime.now().millisecondsSinceEpoch}",
        );
        
        if (result['isSuccess'] == true) { // saveImage는 Map을 반환합니다.
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('이미지가 갤러리에 저장되었습니다.')),
            );
          }
        } else {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('이미지 저장에 실패했습니다.')),
            );
          }
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('이미지를 다운로드할 수 없습니다.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('이미지 저장 중 오류 발생: $e')),
        );
      }
    }
  }

  Future<void> _shareImage(BuildContext context) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        final directory = await getTemporaryDirectory();
        final filePath = '${directory.path}/shared_image.jpg'; // jpg 또는 png 확장자로 저장
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        await Share.shareXFiles([XFile(filePath)], text: '공동체 피드에서 공유된 이미지');
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('이미지를 다운로드할 수 없어 공유할 수 없습니다.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('이미지 공유 중 오류 발생: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: '이미지 저장',
            onPressed: () => _saveImage(context),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: '이미지 공유',
            onPressed: () => _shareImage(context),
          ),
        ],
      ),
      backgroundColor: Colors.black,
      body: Center(
        child: Hero(
          tag: heroTag, // Hero 애니메이션을 위한 태그
          child: PhotoView(
            imageProvider: NetworkImage(imageUrl),
            minScale: PhotoViewComputedScale.contained * 0.8,
            maxScale: PhotoViewComputedScale.covered * 2,
            initialScale: PhotoViewComputedScale.contained,
            backgroundDecoration: const BoxDecoration(
              color: Colors.black,
            ),
            loadingBuilder: (context, event) => Center(
              child: SizedBox(
                width: 20.0,
                height: 20.0,
                child: CircularProgressIndicator(
                  value: event == null
                      ? 0
                      : event.cumulativeBytesLoaded / (event.expectedTotalBytes ?? 1),
                ),
              ),
            ),
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(Icons.broken_image, color: Colors.grey, size: 80),
              );
            },
          ),
        ),
      ),
    );
  }
}
