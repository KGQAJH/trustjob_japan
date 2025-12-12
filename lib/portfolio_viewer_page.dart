import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class PortfolioViewerPage extends StatefulWidget {
  final String userId;
  final String userName;

  const PortfolioViewerPage({
    Key? key,
    required this.userId,
    required this.userName,
  }) : super(key: key);

  @override
  State<PortfolioViewerPage> createState() => _PortfolioViewerPageState();
}

class _PortfolioViewerPageState extends State<PortfolioViewerPage> {
  bool _isDownloading = true;
  double _downloadProgress = 0.0;
  String? _errorMessage;
  String? _filePath;

  @override
  void initState() {
    super.initState();
    _downloadAndOpenFile();
  }

  Future<void> _downloadAndOpenFile() async {
    final apiUrl = '${AppConfig.apiBaseUrl}/portfolio/download/${widget.userId}';

    debugPrint('[PORTFOLIO-VIEWER] Downloading from: $apiUrl');

    try {
      setState(() {
        _isDownloading = true;
        _downloadProgress = 0.0;
        _errorMessage = null;
      });

      // 1. 먼저 HEAD 요청으로 파일 타입 확인
      final dio = Dio();
      final headResponse = await dio.head(apiUrl);

      // Content-Disposition 헤더에서 파일명 추출
      String? fileName;
      String? contentDisposition = headResponse.headers.value('content-disposition');
      if (contentDisposition != null && contentDisposition.contains('filename=')) {
        // filename="xxx.docx" 형식에서 파일명 추출
        final parts = contentDisposition.split('filename=');
        if (parts.length > 1) {
          fileName = parts[1].trim().replaceAll('"', '').replaceAll("'", '').split(';')[0];
        }
      }

      // Content-Type에서 확장자 추출
      String extension = '.pdf'; // 기본값
      final contentType = headResponse.headers.value('content-type');
      if (contentType != null) {
        if (contentType.contains('pdf')) {
          extension = '.pdf';
        } else if (contentType.contains('msword') || contentType.contains('document')) {
          extension = fileName?.endsWith('.docx') == true ? '.docx' : '.doc';
        } else if (contentType.contains('image')) {
          if (contentType.contains('png')) extension = '.png';
          else if (contentType.contains('jpeg') || contentType.contains('jpg')) extension = '.jpg';
        }
      }

      debugPrint('[PORTFOLIO-VIEWER] Content-Type: $contentType');
      debugPrint('[PORTFOLIO-VIEWER] Filename from header: $fileName');
      debugPrint('[PORTFOLIO-VIEWER] Extension: $extension');

      // 2. 임시 디렉토리에 다운로드
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${tempDir.path}/portfolio_${widget.userId}_$timestamp$extension';

      debugPrint('[PORTFOLIO-VIEWER] Download path: $filePath');

      await dio.download(
        apiUrl,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && mounted) {
            setState(() {
              _downloadProgress = received / total;
            });
            debugPrint('[PORTFOLIO-VIEWER] Progress: ${(_downloadProgress * 100).toStringAsFixed(0)}%');
          }
        },
      );

      debugPrint('[PORTFOLIO-VIEWER] Download complete');

      // 2. 파일 존재 확인
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('다운로드된 파일을 찾을 수 없습니다.');
      }

      setState(() {
        _filePath = filePath;
        _isDownloading = false;
      });

      // 3. 파일 열기
      await _openFile(filePath);

    } catch (e) {
      debugPrint('[PORTFOLIO-VIEWER] Error: $e');
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _errorMessage = '파일을 불러올 수 없습니다.\n${e.toString()}';
        });
      }
    }
  }

  Future<void> _openFile(String filePath) async {
    try {
      debugPrint('[PORTFOLIO-VIEWER] Opening file: $filePath');

      // 방법 1: open_file로 시도
      try {
        final result = await OpenFile.open(filePath);
        debugPrint('[PORTFOLIO-VIEWER] Open result: ${result.type} - ${result.message}');

        if (result.type == ResultType.done) {
          debugPrint('[PORTFOLIO-VIEWER] File opened successfully with open_file');

          // 파일이 열렸으므로 화면 닫기
          if (mounted) {
            await Future.delayed(const Duration(milliseconds: 500));
            Navigator.of(context).pop();
          }
          return; // 성공하면 함수 종료
        }
      } catch (e) {
        debugPrint('[PORTFOLIO-VIEWER] open_file failed: $e, trying share_plus...');
      }

      // 방법 2: open_file 실패 시 share_plus로 공유
      debugPrint('[PORTFOLIO-VIEWER] Sharing file with share_plus');

      final xFile = XFile(filePath);
      final result = await Share.shareXFiles(
        [xFile],
        text: '${widget.userName}님의 포트폴리오',
      );

      debugPrint('[PORTFOLIO-VIEWER] Share result: ${result.status}');

      if (mounted) {
        if (result.status == ShareResultStatus.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('파일을 공유했습니다.')),
          );
          await Future.delayed(const Duration(milliseconds: 1000));
          Navigator.of(context).pop();
        } else if (result.status == ShareResultStatus.dismissed) {
          // 사용자가 공유를 취소함
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      debugPrint('[PORTFOLIO-VIEWER] All methods failed: $e');
      if (mounted) {
        setState(() {
          _errorMessage = '파일을 열 수 없습니다.\n$e\n\n파일은 다운로드되었습니다:\n$filePath';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.userName} - 포트폴리오'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Center(
        child: _errorMessage != null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text('닫기'),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: _downloadAndOpenFile,
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                ],
              )
            : _isDownloading
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 100,
                        height: 100,
                        child: Lottie.asset(
                          'assets/lottie/loading_ui.json',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        '포트폴리오 다운로드 중...',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 48),
                        child: LinearProgressIndicator(
                          value: _downloadProgress,
                          backgroundColor: Colors.grey[300],
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${(_downloadProgress * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 64,
                        color: Colors.green,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '다운로드 완료',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '파일을 여는 중...',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  @override
  void dispose() {
    // 임시 파일 정리 (선택사항)
    if (_filePath != null) {
      final file = File(_filePath!);
      if (file.existsSync()) {
        file.delete().catchError((e) {
          debugPrint('[PORTFOLIO-VIEWER] Failed to delete temp file: $e');
          return file; // 에러 발생 시 원본 파일 반환
        });
      }
    }
    super.dispose();
  }
}
