import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/popup/option_marketing_terms.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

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

  // 광고성 정보 알림 설정
  bool _marketingTermsEnabled = false;
  bool _marketingAllEnabled = false;
  bool _marketingPushEnabled = false;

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
      bool isUser = false;
      if (widget.userId.isNotEmpty) {
        // userId가 있으면 개인 회원으로 처리
        queryParam = 'user_id=${widget.userId}';
        isUser = true;
        print('🔍 개인 회원으로 서버 조회: $queryParam');
      } else if ((_corpId ?? widget.corpId) != null &&
          (_corpId ?? widget.corpId) != 'null') {
        // corpId가 있고 'null'이 아니면 기업 회원으로 처리
        queryParam = 'corp_id=${_corpId ?? widget.corpId}';
        isUser = false;
        print('🔍 기업 회원으로 서버 조회: $queryParam');
      } else {
        // 둘 다 없으면 서버 조회 생략
        print('⚠️ userId와 corpId 모두 없음 - 서버 조회 생략');
        return;
      }

      // 1. 알람 설정 로드
      final url =
          Uri.parse('${AppConfig.apiBaseUrl}/alarm_settings?$queryParam');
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

      // 2. 광고성 정보 알림 설정 로드 (users/company 테이블에서)
      String userDataUrl = isUser
          ? '${AppConfig.apiBaseUrl}/user-data?userId=${widget.userId}'
          : '${AppConfig.apiBaseUrl}/corp-data?corpId=${_corpId ?? widget.corpId}';

      final userDataResponse = await http.get(Uri.parse(userDataUrl));

      if (userDataResponse.statusCode == 200) {
        final userData = jsonDecode(userDataResponse.body);

        if (userData != null) {
          final marketingTerms = userData['marketing_terms'];

          _marketingTermsEnabled = marketingTerms is bool
              ? marketingTerms
              : (marketingTerms == 1 || marketingTerms == true);

          // 광고성 정보 알림 전체 토글 상태 설정
          _marketingAllEnabled = _marketingTermsEnabled;
          _marketingPushEnabled = _marketingTermsEnabled;

          print('🔍 광고성 정보 알림 설정 로드:');
          print(
              '  - marketing_terms: $marketingTerms → $_marketingTermsEnabled');
          print('  - _marketingAllEnabled: $_marketingAllEnabled');
          print('  - _marketingPushEnabled: $_marketingPushEnabled');
        }
      }

      // 서버 설정으로 UI 업데이트
      if (mounted) {
        setState(() {});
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
      final url = Uri.parse('${AppConfig.apiBaseUrl}/alarm_settings/update');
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
      // 전체 알림을 OFF하면 채팅, 푸쉬도 OFF
      // 전체 알림을 ON하면 채팅, 푸쉬도 ON
      _chatAlarmEnabled = value;
      _pushAlarmEnabled = value;
    });
    await _saveAlarmSettings();
  }

  // 마케팅 알림 전체 상태 업데이트
  void _updateMarketingAllState() {
    _marketingAllEnabled = _marketingPushEnabled;
  }

  // 마케팅 알림 설정 저장
  Future<void> _saveMarketingSettings(bool value) async {
    try {
      final url =
          Uri.parse('${AppConfig.apiBaseUrl}/marketing-settings/update');
      final body = <String, dynamic>{
        'marketing_terms': value,
      };

      // userId가 있으면 개인 회원으로 처리
      if (widget.userId.isNotEmpty) {
        body['user_id'] = widget.userId;
        print(
            '🔍 개인 회원 마케팅 설정 저장: user_id=${widget.userId}, marketing_terms=$value');
      } else if ((_corpId ?? widget.corpId) != null &&
          (_corpId ?? widget.corpId) != 'null') {
        body['corp_id'] = _corpId ?? widget.corpId;
        print(
            '🔍 기업 회원 마케팅 설정 저장: corp_id=${_corpId ?? widget.corpId}, marketing_terms=$value');
      } else {
        print('⚠️ userId와 corpId 모두 없음 - 마케팅 설정 저장 실패');
        throw Exception('사용자 정보를 찾을 수 없습니다.');
      }

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      print('🔍 마케팅 설정 저장 Response Status: ${response.statusCode}');
      print('🔍 마케팅 설정 저장 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          print('✅ 마케팅 설정 저장 성공');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('광고성 정보 알림 설정이 저장되었습니다.'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 1),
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
      print('❌ 마케팅 설정 저장 실패: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('광고성 정보 알림 설정 저장에 실패했습니다.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // 알림 행 위젯 (서비스 알림용)
  Widget _buildAlarmRow(
      String title, String description, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: _isSaving ? null : onChanged,
          activeColor: Color(0xFFEAB349),
        ),
      ],
    );
  }

  // 간단한 알림 행 위젯 (광고성 정보 알림용)
  Widget _buildSimpleAlarmRow(
      String title, String? description, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.normal,
                ),
              ),
              if (description != null) ...[
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Color(0xFFEAB349),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationBarNomalForm(
            title: '알림 설정',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: _isLoading
                ? Center(
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: Lottie.asset(
                        'assets/lottie/loading_ui.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 20),

                              // 서비스 알림 섹션 헤더
                              const Text(
                                '서비스 알림',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '신청한 정보의 알림과 활동 소식 알림 등의 정보를 푸시로 안내해 드립니다.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // 전체 알림
                              _buildAlarmRow(
                                '전체 알림',
                                '매칭, 지원, 채팅 등 직잡 서비스 전반의 알림을 받습니다.',
                                _notificationAlarmEnabled,
                                _updateNotificationAlarmSetting,
                              ),
                              const SizedBox(height: 16),

                              // 채팅 알림
                              _buildAlarmRow(
                                '채팅 알림',
                                '새로운 채팅 메시지가 도착하면 알림을 받습니다.',
                                _chatAlarmEnabled,
                                _updateChatAlarmSetting,
                              ),
                              const SizedBox(height: 16),

                              // 푸쉬 알림
                              _buildAlarmRow(
                                '푸쉬 알림',
                                '매칭 성공, 지원 현황 등 중요한 활동 알림을 받습니다.',
                                _pushAlarmEnabled,
                                _updatePushAlarmSetting,
                              ),

                              const SizedBox(height: 40),
                              const Divider(
                                  thickness: 8, color: Color(0xFFF5F5F5)),
                              const SizedBox(height: 20),

                              // 광고성 정보 알림 섹션
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    '광고성 정보 알림',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      showMarketingTermsModal(context);
                                    },
                                    child: const Text(
                                      '약관 보기',
                                      style: TextStyle(
                                        color: Color(0xFF667EEA),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '이벤트, 할인 등 다양한 혜택을 빠르게 안내해 드립니다.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // 전체 알림 받기
                              _buildSimpleAlarmRow(
                                '전체 알림 받기',
                                null,
                                _marketingAllEnabled,
                                (value) async {
                                  setState(() {
                                    _marketingAllEnabled = value;
                                    _marketingPushEnabled = value;
                                  });
                                  // 서버에 저장
                                  await _saveMarketingSettings(value);
                                },
                              ),
                              const SizedBox(height: 20),

                              // 푸시 알림
                              Padding(
                                padding: const EdgeInsets.only(left: 24),
                                child: _buildSimpleAlarmRow(
                                  '푸시 알림',
                                  null,
                                  _marketingPushEnabled,
                                  (value) async {
                                    setState(() {
                                      _marketingPushEnabled = value;
                                      _updateMarketingAllState();
                                    });
                                    // 서버에 저장
                                    await _saveMarketingSettings(value);
                                  },
                                ),
                              ),

                              const SizedBox(height: 40),
                              // Bottom safe area padding for Android navigation bar
                              SizedBox(
                                height: MediaQuery.of(context).viewPadding.bottom + 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
