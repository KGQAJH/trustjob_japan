import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'dart:io';

class UploadShortForm extends StatefulWidget {
  final void Function(String) onShortformUploaded;

  const UploadShortForm({Key? key, required this.onShortformUploaded})
      : super(key: key);

  @override
  _UploadShortFormState createState() => _UploadShortFormState();
}

class _UploadShortFormState extends State<UploadShortForm> {
  File? _videoFile;
  VideoPlayerController? _controller;

  Future<void> _pickVideo() async {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(
        source: ImageSource.gallery, maxDuration: const Duration(seconds: 60));
    if (picked != null) {
      setState(() {
        _videoFile = File(picked.path);
      });

      _controller?.dispose(); // 기존 컨트롤러 제거
      _controller = VideoPlayerController.file(_videoFile!)
        ..initialize().then((_) {
          setState(() {});
          _controller!.setLooping(true);
          _controller!.play();
        });

      // 업로드 후 URL 반환 예시
      widget.onShortformUploaded(picked.path); // 실사용 시 업로드 함수에 연결
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 20.0, bottom: 10),
          child: Text("숏폼 영상 등록",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),

        // 🔽 전체 터치 영역 (썸네일 or 영상)
        GestureDetector(
          onTap: _pickVideo,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            width: double.infinity,
            height: 400, // 썸네일 사이즈 조절
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _videoFile != null &&
                    _controller != null &&
                    _controller!.value.isInitialized
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: _controller!.value.aspectRatio,
                      child: VideoPlayer(_controller!),
                    ),
                  )
                : const Center(
                    child: Text(
                      "+ 영상 선택하기\n(최대 200MB)",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
