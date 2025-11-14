import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// Google Play 정책 준수: 위치 권한 명시적 고지 다이얼로그
///
/// Google Play 요구사항:
/// 1. 런타임 권한 요청 전에 명시적 고지 필수
/// 2. 위치 정보 사용 목적 명확히 설명
/// 3. 사용자가 이해하고 동의할 수 있도록 구체적 설명 제공
///
/// 주의: ACCESS_BACKGROUND_LOCATION 권한은 제거됨
/// 앱은 사용 중에만 위치 정보를 사용합니다.
class LocationPermissionDisclosure {
  /// 위치 권한 명시적 고지 다이얼로그 표시
  ///
  /// 이 함수는 위치 권한을 요청하기 전에 호출되어야 합니다.
  /// 사용자에게 위치 정보가 어떻게 사용되는지 명확히 설명합니다.
  static Future<bool> showDisclosureDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false, // 반드시 버튼을 통해 닫도록
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.location_on,
                    color: Color.fromARGB(255, 234, 179, 73),
                    size: 28,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '위치 정보 사용 안내',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '사잇 앱은 다음과 같은 기능을 제공하기 위해 위치 정보를 사용합니다:',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'NotoSansKR',
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 16),
                    _buildFeatureItem(
                      icon: Icons.business,
                      title: '주변 기업 찾기',
                      description: '회원님의 현재 위치를 기반으로 가까운 기업과 일자리를 추천해 드립니다.',
                    ),
                    SizedBox(height: 12),
                    _buildFeatureItem(
                      icon: Icons.map,
                      title: '위치 기반 매칭',
                      description: '출퇴근 거리를 고려한 맞춤형 구인/구직 매칭을 제공합니다.',
                    ),
                    SizedBox(height: 12),
                    _buildFeatureItem(
                      icon: Icons.my_location,
                      title: '현재 위치 기반 검색',
                      description:
                          '앱 사용 중 현재 위치를 활용하여 가장 가까운 일자리와 기업을 빠르게 찾아드립니다.',
                    ),
                    SizedBox(height: 20),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color:
                            Color.fromARGB(255, 234, 179, 73).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Color.fromARGB(255, 234, 179, 73)
                                .withOpacity(0.3)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Color.fromARGB(255, 234, 179, 73),
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '위치 정보는 구직 매칭 서비스 제공 목적으로만 사용되며, 제3자에게 제공되지 않습니다. 언제든지 설정에서 권한을 철회할 수 있습니다.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                                fontFamily: 'NotoSansKR',
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(false); // 거부
                  },
                  child: Text(
                    '나중에',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop(true); // 동의
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 234, 179, 73),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    '동의하고 계속',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
              ],
            );
          },
        ) ??
        false; // null인 경우 false 반환
  }

  /// 기능 설명 아이템 위젯
  static Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Color.fromARGB(255, 234, 179, 73).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: Color.fromARGB(255, 234, 179, 73),
            size: 24,
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
              SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black87,
                  fontFamily: 'NotoSansKR',
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 위치 권한 요청 (명시적 고지 → 런타임 권한 순서)
  ///
  /// Google Play 정책을 준수하여 다음 순서로 진행됩니다:
  /// 1. 명시적 고지 다이얼로그 표시
  /// 2. 사용자 동의 확인
  /// 3. 런타임 위치 권한 요청
  /// 4. 권한 결과 반환
  static Future<LocationPermission> requestLocationPermissionWithDisclosure(
    BuildContext context,
  ) async {
    // 1. 현재 권한 상태 확인
    LocationPermission permission = await Geolocator.checkPermission();

    // 이미 권한이 부여된 경우 바로 반환
    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      return permission;
    }

    // 영구 거부된 경우 설정 화면으로 안내
    if (permission == LocationPermission.deniedForever) {
      await _showOpenSettingsDialog(context);
      return LocationPermission.deniedForever;
    }

    // 2. 명시적 고지 다이얼로그 표시
    bool userConsented = await showDisclosureDialog(context);

    if (!userConsented) {
      return LocationPermission.denied;
    }

    // 3. 런타임 권한 요청
    permission = await Geolocator.requestPermission();

    return permission;
  }

  /// 설정 화면으로 이동 안내 다이얼로그
  static Future<void> _showOpenSettingsDialog(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            '위치 권한 설정',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
            ),
          ),
          content: Text(
            '위치 권한이 거부되어 있습니다.\n주변 기업 검색 기능을 사용하려면 설정에서 위치 권한을 허용해 주세요.',
            style: TextStyle(
              fontSize: 15,
              fontFamily: 'NotoSansKR',
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                '취소',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await Geolocator.openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color.fromARGB(255, 234, 179, 73),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                '설정 열기',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
