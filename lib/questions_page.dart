import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

class QuestionsPage extends StatefulWidget {
  final String userId;
  final String? corpId; // ✅ 추가
  const QuestionsPage({Key? key, required this.userId, this.corpId})
      : super(key: key);

  @override
  _InquiryPageState createState() => _InquiryPageState();
}

class _InquiryPageState extends State<QuestionsPage> {
  final _controller = TextEditingController();
  final _emailController = TextEditingController();
  bool _isSending = false;
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _images = [];
  String? _corpId;
  static const int _maxImages = 3; // ✅ 최대 3장 제한

  static const int _maxLen = 200;
  static const String _endpoint = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'https://api.itlab.io.kr'
          '/questions');

  // ✅ ENV를 쓰든 기본값을 쓰든 항상 /questions가 붙도록 분리
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.itlab.io.kr',
  );

  @override
  void initState() {
    super.initState();
    _loadIds(); // corpId 로드
  }

  Future<void> _loadIds() async {
    final prefs = await SharedPreferences.getInstance();
    _corpId = widget.corpId ??
        prefs.getString('corpId'); // 없으면 null    if (mounted) setState(() {});
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // ⬜ 배경색
      appBar: AppBar(
        title: const Text('문의하기', style: TextStyle(color: Colors.black)),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                // ✅ 가로 중앙 정렬
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: 520), // ✅ 가로 폭 제한(선택)
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center, // ✅ 세로 중앙 정렬
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ✅ 이메일 입력 필드
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: '이메일 주소',
                            hintText: 'example@email.com',
                          ),
                        ),
                        const SizedBox(height: 16),
                        // ✅ 회색 영역 전체 터치 → 이미지 등록 (버튼/아이콘 제거)
                        GestureDetector(
                          onTap: (_images.length < _maxImages && !_isSending)
                              ? _showImageSourceSheet
                              : null,
                          child: Container(
                            width: double.infinity,
                            margin: EdgeInsets.zero,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F7F9),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFE7E7EC)),
                            ),
                            // 이미지가 없으면 텍스트만 중앙에, 있으면 썸네일 그리드
                            child: _images.isEmpty
                                ? const SizedBox(
                                    height: 140,
                                    child: Center(
                                      child: Text(
                                        '이미지 등록',
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.black54),
                                      ),
                                    ),
                                  )
                                : GridView.count(
                                    crossAxisCount: 3,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    children: [
                                      ...List.generate(_images.length, (i) {
                                        final f = _images[i];
                                        return Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Image.file(
                                                File(f.path),
                                                fit: BoxFit.cover,
                                                width: double.infinity,
                                                height: double.infinity,
                                              ),
                                            ),
                                            Positioned(
                                              right: -6,
                                              top: -6,
                                              child: InkWell(
                                                onTap: () => _removeImage(i),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.all(2),
                                                  decoration:
                                                      const BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: Colors.black87,
                                                  ),
                                                  child: const Icon(Icons.close,
                                                      size: 16,
                                                      color: Colors.white),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      }),
                                      // (선택) 빈 칸에 대한 플레이스홀더 없이, 전체 회색 영역 탭으로 추가
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        TextField(
                          controller: _controller,
                          maxLines: null,
                          maxLength: _maxLen,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: '문의 내용을 입력하세요 (최대 200자)',
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _isSending ? null : _submit,
                          child: const Text('문의하기'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickImages() async {
    final remain = _maxImages - _images.length;
    if (remain <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('최대 3장까지 등록 가능합니다')),
      );
      return;
    }
    final picked = await _picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 2048,
    );
    if (picked.isEmpty) return;
    setState(() {
      final exist = _images.map((e) => e.path).toSet();
      // 남은 칸만큼만 추가 (좌측부터 채워짐)
      for (final x in picked.take(remain)) {
        if (!exist.contains(x.path)) _images.add(x);
      }
    });
  }

  Future<void> _pickFromCamera() async {
    if (_images.length >= _maxImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('최대 3장까지 등록 가능합니다')),
      );
      return;
    }
    final shot = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 2048,
    );
    if (shot == null) return;
    setState(() {
      _images.add(shot);
    });
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: false,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('앨범에서 선택'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickImages();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('카메라로 촬영'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickFromCamera();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
    });
  }

  Future<void> _submit() async {
    final msg = _controller.text.trim();
    if (msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('내용을 입력해주세요')),
      );
      return;
    }
    setState(() => _isSending = true);

    try {
      // ✅ 비어있지 않은 필드만 전송
      // ✅ 서버는 multer로 멀티파트를 받습니다. 항상 multipart/form-data로 전송하세요.
      final uri = Uri.parse(_endpoint);
      final req = http.MultipartRequest('POST', uri);

      final uid = widget.userId.trim();
      final cid = (_corpId ?? '').trim();
      final email = _emailController.text.trim();
      if (uid.isNotEmpty) req.fields['userId'] = uid;
      if (cid.isNotEmpty) req.fields['corpId'] = cid;
      if (email.isNotEmpty) req.fields['email'] = email;
      req.fields['message'] = msg;

      // 선택된 이미지가 있다면 첨부
      for (final img in _images) {
        req.files.add(
          await http.MultipartFile.fromPath(
            'images',
            img.path,
            filename: p.basename(img.path),
          ),
        );
      }

      // 디버그
      debugPrint('[INQUIRY] fields=${req.fields}');
      debugPrint(
          '[INQUIRY] files=${req.files.map((f) => f.filename).toList()}');

      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      debugPrint('[INQUIRY] status=${res.statusCode}');
      debugPrint('[INQUIRY] body=${res.body}');
      if (res.statusCode == 200) {
        Navigator.pop(context); // 이전 페이지로
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('문의가 접수되었습니다')),
        );
      } else {
        throw Exception('status ${res.statusCode}');
      }
    } catch (e) {
      debugPrint('[INQUIRY] EXCEPTION=$e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('전송 실패: $e')),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }
}
