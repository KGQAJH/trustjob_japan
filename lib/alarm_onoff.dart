import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/top_navigation_bar_nomal_form.dart';

class AlarmOnoff extends StatefulWidget {
  final String userId;
  final String? corpId;
  final String currentUserType;

  const AlarmOnoff(
      {Key? key,
      required this.userId,
      this.corpId,
      required this.currentUserType})
      : super(key: key);

  @override
  _AlarmOnoffState createState() => _AlarmOnoffState();
}

class _AlarmOnoffState extends State<AlarmOnoff> {
  String? _corpId;
  bool _chatAlarmEnabled = true;
  bool _pushAlarmEnabled = true;
  bool _notificationAlarmEnabled = true;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _corpId = widget.corpId ?? prefs.getString('corpId');

    // 먼저 로컬 설정 불러오기 (빠른 응답)
    _chatAlarmEnabled = prefs.getBool('chatAlarmEnabled') ?? true;
    _pushAlarmEnabled = prefs.getBool('pushAlarmEnabled') ?? true;
    _notificationAlarmEnabled =
        prefs.getBool('notificationAlarmEnabled') ?? true;

    print(
        '🔍 로컬에서 로드된 설정: chat=$_chatAlarmEnabled, push=$_pushAlarmEnabled, notification=$_notificationAlarmEnabled');

    // UI 먼저 업데이트
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }

    // 그 다음 서버에서 알람 설정 불러오기 (백그라운드)
    await _loadServerSettings();
  }

  Future<void> _loadServerSettings() async {
    try {
      // currentUserType 검증 개선
      String queryParam;
      if (widget.userId.isNotEmpty) {
        // userId가 있으면 개인 회원으로 처리
        queryParam = 'user_id=${widget.userId}';
        print('🔍 개인 회원으로 서버 조회: $queryParam');
      } else if ((_corpId ?? widget.corpId) != null &&
          (_corpId ?? widget.corpId) != 'null') {
        // corpId가 있고 'null'이 아니면 기업 회원으로 처리
        queryParam = 'corp_id=${_corpId ?? widget.corpId}';
        print('🔍 기업 회원으로 서버 조회: $queryParam');
      } else {
        // 둘 다 없으면 서버 조회 생략
        print('⚠️ userId와 corpId 모두 없음 - 서버 조회 생략');
        return;
      }

      final url =
          Uri.parse('https://api.itlab.io.kr/alarm_settings?$queryParam');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] && data['settings'] != null) {
          final settings = data['settings'];

          // ✅ 타입 안전하게 변환
          final chatSetting = settings['chat_alarm_enabled'];
          final pushSetting = settings['push_alarm_enabled'];
          final notifSetting = settings['notification_alarm_enabled'];

          _chatAlarmEnabled = chatSetting is bool
              ? chatSetting
              : (chatSetting == 1 || chatSetting == true);
          _pushAlarmEnabled = pushSetting is bool
              ? pushSetting
              : (pushSetting == 1 || pushSetting == true);
          _notificationAlarmEnabled = notifSetting is bool
              ? notifSetting
              : (notifSetting == 1 || notifSetting == true);

          print('🔍 서버에서 로드된 설정값:');
          print('  - chat_alarm_enabled: $chatSetting → $_chatAlarmEnabled');
          print('  - push_alarm_enabled: $pushSetting → $_pushAlarmEnabled');
          print(
              '  - notification_alarm_enabled: $notifSetting → $_notificationAlarmEnabled');

          // 서버 설정으로 UI 업데이트
          if (mounted) {
            setState(() {});
          }
        }
      }
    } catch (e) {
      print('서버에서 알람 설정 로드 실패: $e');
      // 서버 로드 실패 시 로컬 설정을 그대로 유지 (이미 _loadSettings()에서 로드됨)
      print(
          '로컬 설정 유지: chat=$_chatAlarmEnabled, push=$_pushAlarmEnabled, notification=$_notificationAlarmEnabled');
    }
  }

  Future<void> _saveAlarmSettings() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse('https://api.itlab.io.kr/alarm_settings/update');
      final body = <String, dynamic>{
        'chat_alarm_enabled': _chatAlarmEnabled,
        'push_alarm_enabled': _pushAlarmEnabled,
        'notification_alarm_enabled': _notificationAlarmEnabled,
      };

      // userId가 있으면 개인 회원으로 처리
      if (widget.userId.isNotEmpty) {
        body['user_id'] = widget.userId;
        print('🔍 개인 회원으로 서버 저장: user_id=${widget.userId}');
      } else if ((_corpId ?? widget.corpId) != null &&
          (_corpId ?? widget.corpId) != 'null') {
        body['corp_id'] = _corpId ?? widget.corpId;
        print('🔍 기업 회원으로 서버 저장: corp_id=${_corpId ?? widget.corpId}');
      } else {
        print('⚠️ userId와 corpId 모두 없음 - 서버 저장 실패');
        throw Exception('사용자 정보를 찾을 수 없습니다.');
      }

      // 디버깅 로그 추가
      print('🔍 Request URL: $url');
      print('🔍 Request Body: ${jsonEncode(body)}');
      print('🔍 currentUserType: ${widget.currentUserType}');
      print('🔍 userId: ${widget.userId}');
      print('🔍 corpId: ${_corpId ?? widget.corpId}');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      print('🔍 Response Status: ${response.statusCode}');
      print('🔍 Response Body: ${response.body}');

      // 먼저 로컬에 저장 (즉시 반영)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('chatAlarmEnabled', _chatAlarmEnabled);
      await prefs.setBool('pushAlarmEnabled', _pushAlarmEnabled);
      await prefs.setBool(
          'notificationAlarmEnabled', _notificationAlarmEnabled);

      print(
          '✅ 로컬 저장 완료: chat=$_chatAlarmEnabled, push=$_pushAlarmEnabled, notification=$_notificationAlarmEnabled');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          print('✅ 서버 저장 성공');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('알람 설정이 저장되었습니다.'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          throw Exception('서버 응답 오류: ${data['message'] ?? 'Unknown error'}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('알람 설정 저장 실패: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('알람 설정 저장에 실패했습니다.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _updateChatAlarmSetting(bool value) async {
    setState(() {
      _chatAlarmEnabled = value;
    });
    await _saveAlarmSettings();
  }

  Future<void> _updatePushAlarmSetting(bool value) async {
    setState(() {
      _pushAlarmEnabled = value;
    });
    await _saveAlarmSettings();
  }

  Future<void> _updateNotificationAlarmSetting(bool value) async {
    setState(() {
      _notificationAlarmEnabled = value;
    });
    await _saveAlarmSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationBarNomalForm(
            title: '알람 설정',
            onBack: () => Navigator.pop(context),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints:
                              BoxConstraints(minHeight: constraints.maxHeight),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                              // 알림 설정
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[200]!),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          '알림',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '새로운 알림',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Switch(
                                      value: _notificationAlarmEnabled,
                                      onChanged: _isSaving
                                          ? null
                                          : _updateNotificationAlarmSetting,
                                      activeColor: Colors.blue,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // 채팅 알람 설정
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[200]!),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          '채팅 알람',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '새로운 채팅 메시지 알림',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Switch(
                                      value: _chatAlarmEnabled,
                                      onChanged: _isSaving
                                          ? null
                                          : _updateChatAlarmSetting,
                                      activeColor: Colors.blue,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // 푸쉬 알람 설정
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[200]!),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          '푸쉬 알람',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '앱이 백그라운드일 때 알림',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Switch(
                                      value: _pushAlarmEnabled,
                                      onChanged: _isSaving
                                          ? null
                                          : _updatePushAlarmSetting,
                                      activeColor: Colors.blue,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 40),

                              // 안내 텍스트
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.blue[50],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: Colors.blue[600],
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _isSaving
                                            ? '설정을 저장하는 중...'
                                            : '알람 설정은 즉시 적용됩니다.',
                                        style: TextStyle(
                                          color: Colors.blue[800],
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    if (_isSaving)
                                      const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                  ],
                                ),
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
          ),
        ],
      ),
    );
  }
}
