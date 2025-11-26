import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'components/top_navigation_bar_nomal_form.dart'; // ✅ 추가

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

  // ✅ 문의 유형 드롭다운
  String _inquiryType = '일반문의'; // 기본값
  final List<String> _inquiryTypes = ['일반문의', '신고', '버그', '광고문의'];

  // ✅ 폼 유효성 검사 - 이메일과 문의내용이 모두 입력되어야 활성화
  bool get _canSubmit {
    final email = _emailController.text.trim();
    final message = _controller.text.trim();
    return email.isNotEmpty && message.isNotEmpty && !_isSending;
  }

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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // ⬜ 배경색
      body: Column(
        children: [
          TopNavigationBarNomalForm(
            title: '문의하기',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: Center(
                    // ✅ 가로 중앙 정렬만
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 20),
                            // 안내 문구
                            const Text(
                              '궁금한 점이 있으신가요?',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '이용하며 느끼신 불편한 점이나 바라는 점을 알려주세요.\n소중한 의견으로 더 나은 서비스를 만들어 나가겠습니다.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '문의와 답변 경과 단계는 24시간 이상 소요될 수 있습니다.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[500],
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 32),
                            // ✅ 문의 유형 드롭다운
                            DropdownButtonFormField<String>(
                              value: _inquiryType,
                              dropdownColor: Colors.white, // ✅ 드롭다운 메뉴 배경색 흰색
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: '문의 유형',
                                filled: true, // ✅ 배경색 채우기 활성화
                                fillColor: Colors.white, // ✅ 입력 필드 배경색 흰색
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              items: _inquiryTypes.map((String type) {
                                return DropdownMenuItem<String>(
                                  value: type,
                                  child: Text(type),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _inquiryType = newValue;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                            // ✅ 이메일 입력 필드
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              onChanged: (_) => setState(() {}), // 입력 상태 변경 시 UI 업데이트
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: '이메일 주소',
                                hintText: 'example@email.com',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // ✅ 회색 영역 전체 터치 → 이미지 등록 (버튼/아이콘 제거)
                            GestureDetector(
                              onTap:
                                  (_images.length < _maxImages && !_isSending)
                                      ? _showImageSourceSheet
                                      : null,
                              child: Container(
                                width: double.infinity,
                                margin: EdgeInsets.zero,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7F7F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: const Color(0xFFE7E7EC)),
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
                                                    onTap: () =>
                                                        _removeImage(i),
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              2),
                                                      decoration:
                                                          const BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: Colors.black87,
                                                      ),
                                                      child: const Icon(
                                                          Icons.close,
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
                              onChanged: (_) => setState(() {}), // 입력 상태 변경 시 UI 업데이트
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: '의견을 남겨주세요',
                                alignLabelWithHint: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 12),
                            // 첨부 파일 안내
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '※ 이미지는 20MB 이내, 3개까지 첨부 가능합니다.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '※ 내용 상세 이미지(캡쳐, 카드, 주민번호 등)가 포함되지 않은 경우 답변 지연 및 답변 불가 할 수 있으니, 가급적 이미지를 첨부해주세요.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            // 제출 버튼
                            SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _canSubmit ? _submit : null, // ✅ 이메일과 문의내용이 모두 입력되어야 활성화
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _canSubmit ? Color(0xFFEAB349) : Colors.grey[400], // ✅ 비활성화 시 회색
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: _isSending
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      )
                                    : const Text(
                                        '접수하기',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            // Bottom safe area padding for Android navigation bar
                            SizedBox(
                              height: MediaQuery.of(context).viewPadding.bottom + 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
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
      req.fields['inquiryType'] = _inquiryType; // ✅ 문의 유형 전송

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
        if (mounted) {
          Navigator.pop(context); // 이전 페이지로
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('문의가 접수되었습니다')),
          );
        }
      } else {
        throw Exception('status ${res.statusCode}');
      }
    } catch (e) {
      debugPrint('[INQUIRY] EXCEPTION=$e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('전송 실패: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }
}
