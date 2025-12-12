import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// 신고하기 다이얼로그 위젯
/// 유저가 기업을 신고하거나, 기업이 유저를 신고할 때 사용
class ReportDialog {
  /// 신고 다이얼로그 표시
  ///
  /// [context] - BuildContext
  /// [reporterId] - 신고하는 사람의 ID
  /// [reporterType] - 신고하는 사람의 타입 ('user' 또는 'corp')
  /// [reportedId] - 신고당하는 사람/기업의 ID
  /// [reportedType] - 신고당하는 타입 ('user' 또는 'corp')
  /// [reportedName] - 신고당하는 사람/기업의 이름
  /// [onReportComplete] - 신고 완료 후 콜백
  static void show({
    required BuildContext context,
    required String reporterId,
    required String reporterType,
    required String reportedId,
    required String reportedType,
    required String reportedName,
    VoidCallback? onReportComplete,
  }) {
    String? selectedReason;

    final reasons = [
      '부적절한 콘텐츠',
      '허위 정보',
      '스팸/광고',
      '욕설/비방',
      '기타',
    ];

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(
                '$reportedName 신고하기',
                style: const TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '신고 사유를 선택해주세요',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...reasons.map((reason) {
                    return RadioListTile<String>(
                      title: Text(
                        reason,
                        style: const TextStyle(
                          fontFamily: 'NotoSansKR',
                          fontSize: 14,
                        ),
                      ),
                      value: reason,
                      groupValue: selectedReason,
                      onChanged: (value) {
                        setState(() {
                          selectedReason = value;
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    );
                  }).toList(),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    '취소',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: selectedReason == null
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          _submitReport(
                            context: context,
                            reporterId: reporterId,
                            reporterType: reporterType,
                            reportedId: reportedId,
                            reportedType: reportedType,
                            reason: selectedReason!,
                            onComplete: onReportComplete,
                          );
                        },
                  child: const Text(
                    '신고',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// 게시물 신고 다이얼로그 표시
  ///
  /// [context] - BuildContext
  /// [reporterId] - 신고하는 사람의 ID
  /// [reporterType] - 신고하는 사람의 타입 ('user' 또는 'corp')
  /// [postId] - 신고하는 게시물의 ID
  /// [postTitle] - 게시물 제목
  /// [onReportComplete] - 신고 완료 후 콜백
  static void showPostReport({
    required BuildContext context,
    required String reporterId,
    required String reporterType,
    required String postId,
    required String postTitle,
    VoidCallback? onReportComplete,
  }) {
    String? selectedReason;

    final reasons = [
      '부적절한 콘텐츠',
      '허위 정보',
      '스팸/광고',
      '욕설/비방',
      '사기 의심',
      '기타',
    ];

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text(
                '게시물 신고하기',
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '게시물: $postTitle',
                    style: const TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '신고 사유를 선택해주세요',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...reasons.map((reason) {
                    return RadioListTile<String>(
                      title: Text(
                        reason,
                        style: const TextStyle(
                          fontFamily: 'NotoSansKR',
                          fontSize: 14,
                        ),
                      ),
                      value: reason,
                      groupValue: selectedReason,
                      onChanged: (value) {
                        setState(() {
                          selectedReason = value;
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    );
                  }),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    '취소',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: selectedReason == null
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          _submitPostReport(
                            context: context,
                            reporterId: reporterId,
                            reporterType: reporterType,
                            postId: postId,
                            reason: selectedReason!,
                            onComplete: onReportComplete,
                          );
                        },
                  child: const Text(
                    '신고',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// 게시물 신고 제출 (DB에 저장)
  static Future<void> _submitPostReport({
    required BuildContext context,
    required String reporterId,
    required String reporterType,
    required String postId,
    required String reason,
    VoidCallback? onComplete,
  }) async {
    try {
      final requestBody = {
        'reporter_id': reporterId,
        'reporter_type': reporterType,
        'reported_id': postId,
        'reported_type': 'job_post',
        'reason': reason,
      };
      debugPrint('[신고 API 요청] $requestBody');

      final url = Uri.parse('${AppConfig.apiBaseUrl}/reports');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      debugPrint('[신고 API 응답] statusCode: ${response.statusCode}, body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showReportConfirmation(context);
        onComplete?.call();
      } else {
        try {
          final responseData = jsonDecode(response.body);
          final message = responseData['message'] ?? '신고 제출에 실패했습니다.';
          _showErrorDialog(context, message);
        } catch (_) {
          _showErrorDialog(context, '신고 제출에 실패했습니다.');
        }
      }
    } catch (e) {
      debugPrint('게시물 신고 제출 중 오류: $e');
      _showErrorDialog(context, '신고 제출 중 오류가 발생했습니다.');
    }
  }

  /// 신고 제출 (DB에 저장)
  static Future<void> _submitReport({
    required BuildContext context,
    required String reporterId,
    required String reporterType,
    required String reportedId,
    required String reportedType,
    required String reason,
    VoidCallback? onComplete,
  }) async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/reports');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'reporter_id': reporterId,
          'reporter_type': reporterType,
          'reported_id': reportedId,
          'reported_type': reportedType,
          'reason': reason,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showReportConfirmation(context);
        onComplete?.call();
      } else {
        // 서버 응답 메시지 파싱
        try {
          final responseData = jsonDecode(response.body);
          final message = responseData['message'] ?? '신고 제출에 실패했습니다.';
          _showErrorDialog(context, message);
        } catch (_) {
          _showErrorDialog(context, '신고 제출에 실패했습니다.');
        }
      }
    } catch (e) {
      debugPrint('신고 제출 중 오류: $e');
      _showErrorDialog(context, '신고 제출 중 오류가 발생했습니다.');
    }
  }

  /// 신고 완료 확인 다이얼로그
  static void _showReportConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            '신고 완료',
            style: TextStyle(
              fontFamily: 'NotoSansKR',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            '신고가 접수되었습니다.',
            style: TextStyle(fontFamily: 'NotoSansKR'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                '확인',
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  color: Colors.blue,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 오류 다이얼로그
  static void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            '오류',
            style: TextStyle(
              fontFamily: 'NotoSansKR',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            message,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                '확인',
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  color: Colors.blue,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
