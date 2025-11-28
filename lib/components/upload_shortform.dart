import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_compress/video_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'dart:io';

class UploadShortForm extends StatefulWidget {
  final void Function(File) onShortformUploaded;
  final void Function()? onShortformDeleted; // ✅ 삭제 콜백 추가
  final void Function(bool)? onCompressionStateChanged; // ✅ 압축 상태 변경 콜백
  final String? initialVideoPath; // ✅ 초기 비디오 경로 (로컬 파일)
  final String? initialVideoUrl; // ✅ 초기 비디오 URL (S3 등)

  const UploadShortForm({
    Key? key,
    required this.onShortformUploaded,
    this.onShortformDeleted,
    this.onCompressionStateChanged,
    this.initialVideoPath,
    this.initialVideoUrl,
  }) : super(key: key);

  @override
  _UploadShortFormState createState() => _UploadShortFormState();
}

class _UploadShortFormState extends State<UploadShortForm> with TickerProviderStateMixin {
  File? _videoFile;
  VideoPlayerController? _controller;
  bool _isPicking = false; // ✅ 중복 호출 방지 플래그
  bool _isCompressing = false; // ✅ 압축 중 플래그
  double _compressionProgress = 0.0; // ✅ 압축 진행률
  
  // 이미지 애니메이션
  AnimationController? _imageAnimationController;
  Animation<double>? _scaleAnimation;
  Animation<double>? _rotationAnimation;
  bool _hasAnimated = false; // 1회만 실행

  @override
  void initState() {
    super.initState();
    
    // 이미지 애니메이션 컨트롤러 초기화
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _imageAnimationController = controller;
    
    // Scale 애니메이션: 1.0 -> 2.0 -> 1.0
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 2.0).chain(
        CurveTween(curve: Curves.easeOut),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 2.0, end: 1.0).chain(
        CurveTween(curve: Curves.easeIn),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 0.4),
    ]).animate(controller);
    
    // Rotation 애니메이션: 0 -> -15도 -> 15도 -> 0 (갸우뚱)
    _rotationAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.0), weight: 0.4),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15), // -15도 (라디안)
      TweenSequenceItem(tween: Tween(begin: -0.26, end: 0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15), // 15도
      TweenSequenceItem(tween: Tween(begin: 0.26, end: 0.0).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.3), // 0도로 복귀
    ]).animate(controller);
    
    // ✅ 캐시된 비디오 경로 또는 URL이 있으면 복원
    if (widget.initialVideoPath != null && widget.initialVideoPath!.isNotEmpty) {
      _loadInitialVideo(widget.initialVideoPath!);
    } else if (widget.initialVideoUrl != null && widget.initialVideoUrl!.isNotEmpty) {
      _loadInitialVideoFromUrl(widget.initialVideoUrl!);
    } else {
      // 비디오가 없을 때만 애니메이션 실행
      _startImageAnimation();
    }
  }
  
  void _startImageAnimation() {
    if (!_hasAnimated && _videoFile == null && _imageAnimationController != null) {
      _hasAnimated = true;
      _imageAnimationController!.forward();
    }
  }

  @override
  void didUpdateWidget(UploadShortForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // ✅ initialVideoPath 또는 initialVideoUrl이 변경되었을 때 비디오 다시 로드
    if (widget.initialVideoPath != oldWidget.initialVideoPath) {
      if (widget.initialVideoPath != null && widget.initialVideoPath!.isNotEmpty) {
        print('[INFO] initialVideoPath 변경 감지: ${widget.initialVideoPath}');
        _loadInitialVideo(widget.initialVideoPath!);
      }
    } else if (widget.initialVideoUrl != oldWidget.initialVideoUrl) {
      if (widget.initialVideoUrl != null && widget.initialVideoUrl!.isNotEmpty) {
        print('[INFO] initialVideoUrl 변경 감지: ${widget.initialVideoUrl}');
        _loadInitialVideoFromUrl(widget.initialVideoUrl!);
      } else if (widget.initialVideoPath == null || widget.initialVideoPath!.isEmpty) {
        // 비디오가 제거되었을 때 애니메이션 실행 (1회만)
        if (!_hasAnimated && _videoFile == null) {
          _startImageAnimation();
        }
      }
    }
  }

  /// 캐시된 비디오 로드
  Future<void> _loadInitialVideo(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      print('[WARN] 캐시된 비디오 파일이 존재하지 않음: $path');
      return;
    }

    print('[INFO] 캐시된 비디오 복원: $path');
    setState(() {
      _videoFile = file;
    });

    _controller?.dispose();
    _controller = VideoPlayerController.file(_videoFile!)
      ..initialize().then((_) {
        if (mounted) {
          setState(() {});
          _controller!.setLooping(true);
          _controller!.play();
        }
      }).catchError((error) {
        print('[ERROR] 비디오 초기화 실패: $error');
      });
  }

  Future<void> _loadInitialVideoFromUrl(String url) async {
    print('[INFO] DB에서 숏폼 URL 복원: $url');

    _controller?.dispose();
    _controller = VideoPlayerController.networkUrl(Uri.parse(url))
      ..initialize().then((_) {
        if (mounted) {
          setState(() {});
          _controller!.setLooping(true);
          _controller!.play();
        }
      }).catchError((error) {
        print('[ERROR] 비디오 URL 초기화 실패: $error');
      });
  }

  Future<void> _pickVideo() async {
    // ✅ 이미 선택 중이면 무시
    if (_isPicking) {
      print('[INFO] 비디오 선택이 이미 진행 중입니다.');
      return;
    }

    setState(() {
      _isPicking = true;
    });

    try {
      print('[INFO] 비디오 선택 시작...');
      final picker = ImagePicker();

      // ✅ image_picker가 자체적으로 권한을 처리하므로 바로 호출
      final picked = await picker.pickVideo(
          source: ImageSource.gallery,
          maxDuration: const Duration(seconds: 60));

      if (picked != null) {
        print('[INFO] 비디오 선택 완료: ${picked.path}');
        final originalFile = File(picked.path);
        final originalSize = await originalFile.length();
        print('[INFO] 원본 파일 크기: ${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB');

        // ✅ 비디오 압축 시작
        setState(() {
          _isCompressing = true;
          _compressionProgress = 0.0;
        });
        widget.onCompressionStateChanged?.call(true); // 압축 시작 알림

        print('[INFO] 비디오 압축 시작...');

        // 압축 진행률 구독
        final subscription = VideoCompress.compressProgress$.subscribe((progress) {
          if (mounted) {
            setState(() {
              _compressionProgress = progress / 100.0;
            });
            print('[INFO] 압축 진행률: ${progress.toStringAsFixed(1)}%');
          }
        });

        try {
          final info = await VideoCompress.compressVideo(
            picked.path,
            quality: VideoQuality.MediumQuality,
            deleteOrigin: false,
            includeAudio: true,
          );

          subscription.unsubscribe();

          if (info != null && info.file != null) {
            final tempCompressedFile = info.file!;
            final compressedSize = await tempCompressedFile.length();
            final compressionRatio = ((1 - compressedSize / originalSize) * 100).toStringAsFixed(1);

            print('[INFO] 압축 완료!');
            print('[INFO] 압축된 파일 크기: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB');
            print('[INFO] 압축률: $compressionRatio%');

            // ✅ 임시 파일을 영구 저장소로 복사
            try {
              final appDir = await getApplicationDocumentsDirectory();
              final timestamp = DateTime.now().millisecondsSinceEpoch;
              final permanentPath = '${appDir.path}/shortform_$timestamp.mp4';
              final permanentFile = await tempCompressedFile.copy(permanentPath);

              print('[INFO] 비디오를 영구 저장소로 복사: $permanentPath');

              setState(() {
                _videoFile = permanentFile;
                _isCompressing = false;
              });
              widget.onCompressionStateChanged?.call(false); // 압축 완료 알림

              _controller?.dispose(); // 기존 컨트롤러 제거
              _controller = VideoPlayerController.file(_videoFile!)
                ..initialize().then((_) {
                  if (mounted) {
                    setState(() {});
                    _controller!.setLooping(true);
                    _controller!.play();
                  }
                });

              // 영구 저장된 파일 업로드
              widget.onShortformUploaded(_videoFile!);
            } catch (e) {
              print('[ERROR] 파일 복사 실패: $e');
              // 복사 실패 시 임시 파일 사용
              setState(() {
                _videoFile = tempCompressedFile;
                _isCompressing = false;
              });
              widget.onCompressionStateChanged?.call(false); // 압축 완료 알림

              _controller?.dispose();
              _controller = VideoPlayerController.file(_videoFile!)
                ..initialize().then((_) {
                  if (mounted) {
                    setState(() {});
                    _controller!.setLooping(true);
                    _controller!.play();
                  }
                });

              widget.onShortformUploaded(_videoFile!);
            }
          } else {
            print('[WARN] 압축 실패, 원본 파일 사용');
            subscription.unsubscribe();

            // ✅ 원본 파일도 영구 저장소로 복사
            try {
              final appDir = await getApplicationDocumentsDirectory();
              final timestamp = DateTime.now().millisecondsSinceEpoch;
              final permanentPath = '${appDir.path}/shortform_original_$timestamp.mp4';
              final permanentFile = await originalFile.copy(permanentPath);

              print('[INFO] 원본 비디오를 영구 저장소로 복사: $permanentPath');

              setState(() {
                _videoFile = permanentFile;
                _isCompressing = false;
              });
              widget.onCompressionStateChanged?.call(false); // 압축 완료 알림

              _controller?.dispose();
              _controller = VideoPlayerController.file(_videoFile!)
                ..initialize().then((_) {
                  if (mounted) {
                    setState(() {});
                    _controller!.setLooping(true);
                    _controller!.play();
                  }
                });

              widget.onShortformUploaded(_videoFile!);
            } catch (e) {
              print('[ERROR] 원본 파일 복사 실패: $e');
              // 복사 실패 시 원본 파일 직접 사용
              setState(() {
                _videoFile = originalFile;
                _isCompressing = false;
              });
              widget.onCompressionStateChanged?.call(false); // 압축 완료 알림

              _controller?.dispose();
              _controller = VideoPlayerController.file(_videoFile!)
                ..initialize().then((_) {
                  if (mounted) {
                    setState(() {});
                    _controller!.setLooping(true);
                    _controller!.play();
                  }
                });

              widget.onShortformUploaded(_videoFile!);
            }
          }
        } catch (e) {
          print('[ERROR] 압축 중 오류: $e');
          subscription.unsubscribe();

          // ✅ 압축 실패 시 원본을 영구 저장소로 복사
          try {
            final appDir = await getApplicationDocumentsDirectory();
            final timestamp = DateTime.now().millisecondsSinceEpoch;
            final permanentPath = '${appDir.path}/shortform_original_$timestamp.mp4';
            final permanentFile = await originalFile.copy(permanentPath);

            print('[INFO] 압축 실패 - 원본 비디오를 영구 저장소로 복사: $permanentPath');

            setState(() {
              _videoFile = permanentFile;
              _isCompressing = false;
            });
            widget.onCompressionStateChanged?.call(false); // 압축 완료 알림

            _controller?.dispose();
            _controller = VideoPlayerController.file(_videoFile!)
              ..initialize().then((_) {
                if (mounted) {
                  setState(() {});
                  _controller!.setLooping(true);
                  _controller!.play();
                }
              });

            widget.onShortformUploaded(_videoFile!);
          } catch (copyError) {
            print('[ERROR] 원본 파일 복사 실패: $copyError');
            // 복사도 실패 시 원본 파일 직접 사용
            setState(() {
              _videoFile = originalFile;
              _isCompressing = false;
            });
            widget.onCompressionStateChanged?.call(false); // 압축 완료 알림

            _controller?.dispose();
            _controller = VideoPlayerController.file(_videoFile!)
              ..initialize().then((_) {
                if (mounted) {
                  setState(() {});
                  _controller!.setLooping(true);
                  _controller!.play();
                }
              });

            widget.onShortformUploaded(_videoFile!);
          }
        }
      } else {
        print('[INFO] 비디오 선택 취소됨');
      }
    } on PlatformException catch (e) {
      print('[ERROR] PlatformException 발생: ${e.code} - ${e.message}');

      // ✅ 권한 거부 에러인 경우 설정 안내
      if (e.code == 'photo_access_denied') {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('사진 접근 권한 필요'),
              content: const Text('비디오를 선택하려면 사진 라이브러리 접근 권한이 필요합니다.\n설정 > 사잇 > 사진에서 권한을 허용해주세요.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('확인'),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await openAppSettings();
                  },
                  child: const Text('설정 열기'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      print('[ERROR] 비디오 선택 실패: $e');
      // 일반 에러는 스낵바로 안내
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('비디오 선택 중 오류가 발생했습니다. 다시 시도해주세요.')),
        );
      }
    } finally {
      // ✅ 완료 후 플래그 해제
      setState(() {
        _isPicking = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _imageAnimationController?.dispose();
    VideoCompress.cancelCompression(); // ✅ 압축 취소
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double frameSize =
        (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 480.0);

    return Center(
      child: Stack(
        children: [
          GestureDetector(
            onTap: _pickVideo,
            child: Container(
              width: frameSize,
              height: frameSize,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEAB349).withOpacity(0.35),
                    blurRadius: 32,
                    spreadRadius: 0,
                    offset: Offset.zero,
                  ),
                ],
              ),
              child: _isCompressing
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 80,
                            height: 80,
                            child: Lottie.asset(
                              'assets/lottie/loading_ui.json',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "압축 중... ${(_compressionProgress * 100).toStringAsFixed(0)}%",
                            style:
                                const TextStyle(fontSize: 14, color: Colors.black87),
                          ),
                        ],
                      ),
                    )
                  : _controller != null &&
                          _controller!.value.isInitialized
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: AspectRatio(
                            aspectRatio: _controller!.value.aspectRatio,
                            child: VideoPlayer(_controller!),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _imageAnimationController != null && _scaleAnimation != null && _rotationAnimation != null
                                ? AnimatedBuilder(
                                    animation: _imageAnimationController!,
                                    builder: (context, child) {
                                      return Transform.scale(
                                        scale: _scaleAnimation!.value,
                                        child: Transform.rotate(
                                          angle: _rotationAnimation!.value,
                                          child: Image.asset(
                                            'assets/icon_img/input/short_form.png',
                                            width: frameSize * 0.4,
                                            height: frameSize * 0.4,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : Image.asset(
                                    'assets/icon_img/input/short_form.png',
                                    width: frameSize * 0.4,
                                    height: frameSize * 0.4,
                                    fit: BoxFit.contain,
                                  ),
                            const SizedBox(height: 16),
                            const Text(
                              "영상 선택하기",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              "(최대 200MB)",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
            ),
          ),
          if (_controller != null && _controller!.value.isInitialized && !_isCompressing && widget.onShortformDeleted != null)
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('숏폼 삭제'),
                      content: const Text('등록된 숏폼을 삭제하시겠습니까?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('취소'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() {
                              _videoFile = null;
                              _controller?.dispose();
                              _controller = null;
                            });
                            widget.onShortformDeleted?.call();
                          },
                          child: const Text('삭제', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
