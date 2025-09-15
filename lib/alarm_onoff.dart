import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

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

    // 서버에서 알람 설정 불러오기
    await _loadServerSettings();

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadServerSettings() async {
    try {
      // currentUserType 검증 추가
      String queryParam;
      if (widget.currentUserType == 'user' && widget.userId.isNotEmpty) {
        queryParam = 'user_id=${widget.userId}';
      } else if (widget.currentUserType == 'corp' ||
          (_corpId ?? widget.corpId) != null) {
        queryParam = 'corp_id=${_corpId ?? widget.corpId}';
      } else {
        // 타입을 결정할 수 없으면 corpId로 시도
        queryParam = 'corp_id=${_corpId ?? widget.corpId}';
      }

      final url =
          Uri.parse('http://15.165.253.125:3000/alarm_settings?$queryParam');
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
        }
      }
    } catch (e) {
      print('서버에서 알람 설정 로드 실패: $e');
      // 실패 시 기본값으로 리셋하지 말고 기존 값 유지
      // 또는 SharedPreferences에서 마지막 설정 불러오기
      final prefs = await SharedPreferences.getInstance();
      _chatAlarmEnabled = prefs.getBool('chatAlarmEnabled') ?? true;
      _pushAlarmEnabled = prefs.getBool('pushAlarmEnabled') ?? true;
      _notificationAlarmEnabled =
          prefs.getBool('notificationAlarmEnabled') ?? true;
    }
  }

  Future<void> _saveAlarmSettings() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse('http://15.165.253.125:3000/alarm_settings/update');
      final body = {
        // 임시 해결책: corpId가 있으면 corp로 처리
        if (widget.currentUserType == 'user' ||
            (widget.userId.isNotEmpty && widget.currentUserType.isEmpty))
          'user_id': widget.userId,
        if (widget.currentUserType == 'corp' ||
            (_corpId ?? widget.corpId) != null)
          'corp_id': _corpId ?? widget.corpId,
        'chat_alarm_enabled': _chatAlarmEnabled,
        'push_alarm_enabled': _pushAlarmEnabled,
        'notification_alarm_enabled': _notificationAlarmEnabled,
      };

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

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          // 로컬에도 저장
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('chatAlarmEnabled', _chatAlarmEnabled);
          await prefs.setBool('pushAlarmEnabled', _pushAlarmEnabled);
          await prefs.setBool(
              'notificationAlarmEnabled', _notificationAlarmEnabled);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('알람 설정이 저장되었습니다.'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          throw Exception('서버 응답 오류');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}');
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
      appBar: AppBar(
        title: const Text('알람 설정', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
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
    );
  }
}
