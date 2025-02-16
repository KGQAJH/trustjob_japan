import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form.dart';

class UserProfile extends StatefulWidget {
  @override
  _UserProfileState createState() => _UserProfileState();
}

class _UserProfileState extends State<UserProfile> {
  bool isLoading = false; // 데이터 로딩 없음
  bool isPhotoUpdated  = false;
  Map<String, dynamic> userInfo = {
    "name" : "백두팔",
    "birthdate": "1989-08-20",
    "phone": "010-9263-5158",
    "address": "서울 금천구 독산로 24",
    "detailed_address": "52-3",

    // 학력 정보
    "education": {
      "degree": "대학교",
      "status": "졸업 예정",
      "school": "한성 대학교",
      "period": "2020-02-26 ~ 2025-03-13",
    },

    // 경력 정보
    "career": {
      "company": "감컴퍼니",
      "status": "재직 중",
      "period": "2000-02-15 ~ 2020-05-24",
    },

    // 채용 조건
    "recruitment": {
      "type": ["알바", "정규직", "계약직", "파견직", "인턴"],
      "location": ["서울 전체", "경기 전체", "인천 전체"],
      "job": ["서빙", "매장 관리/판매", "놀이공원/테마파크"],
      "min_period": 1,
      "start_date": "상관없음",
      "salary": 0,
    },

    // 키워드
    "keywords": {
      "skills": ["개발", "데이터 분석"],
      "mbti": ["INTJ", "INTP", "ENTJ"],
      "strengths": ["전략적", "독립적", "계획적"],
      "introduction": "안녕하세요 저는 어렸을 적부터 강인함을 몸에 두루두루 두루치기요",
    },
  };

  @override
  void initState() {
    super.initState();
    _loadProfileState(); // ✅ 페이지 진입 시 상태값 불러오기
  }

  // 🔹 기존 상태값 불러오기 (예제: 로컬 저장소 또는 API 호출)
  void _loadProfileState() {
    // 예제: 저장된 프로필 변경 여부 가져오기 (API 또는 SharedPreferences 활용 가능)
    setState(() {
      isPhotoUpdated = userInfo['isPhotoUpdated'] ?? false; // ✅ 기존 상태값 적용
    });
  }

  // 🔹 사진 변경 상태 토글
  void _togglePhotoUpdate() {
    setState(() {
      isPhotoUpdated = !isPhotoUpdated;
    });

    print(isPhotoUpdated ? "찜 (체크됨)" : "찜 (체크해제)");
  }


  /* 
  Future<void> fetchUserInfo(int userId) async {
    final url = Uri.parse('http://43.203.226.194:3000/userDB-nomal/1'); // ✅ 원래 API 호출

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        print("🔹 사용자 정보: $data");
      } else {
        print("❌ API 요청 실패: ${response.statusCode}");
      }
    } catch (e) {
      print("❌ 네트워크 오류: $e");
    }
  }
  */

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading
          ? Center(child: CircularProgressIndicator()) // 데이터 로딩 중
          : SingleChildScrollView(
              child: Column(
                children: [
                  const FixedBar(),
                  const TopNavigationBarNomalForm(title: "상세 정보"),

                  // 🔹 프로필 프레임 (연필 아이콘 제거 & 사진 변경 프레임 배치)
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      _buildUserImage(screenWidth, screenHeight),
                      
                      // 🔹 프로필 사진 변경 아이콘
                    ]
                  ),
                  SizedBox(height: 20),
                  // 🔹 사용자 상세 정보
                  _buildUserDetails(context, screenWidth),
                ],
              ),
            ),
    );
  }


  Widget _buildUserImage(double screenWidth, double screenHeight) {
    return Stack(
      children: [
        // 🔹 기본 프로필 프레임
        Container(
          width: screenWidth,
          height: screenHeight * 0.4,
          decoration: BoxDecoration(
            color: Colors.grey[300],
          ),
          child: Icon(Icons.person, size: screenWidth * 0.4, color: Colors.grey[700]),
        ),

        // 🔹 하단 → 상단 보라색 그라데이션 효과
        Positioned(
          bottom: 0, // 하단부터 시작
          left: 0,
          right: 0,
          child: Container(
            width: screenWidth,
            height: 120, // 그라데이션 높이 설정
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0xFF9B59B6).withOpacity(0.5), // 보라색 (중간)
                  Colors.transparent, // 투명
                ],
              ),
            ),
          ),
        ),

        // 🔹 사용자 이름 표시 (왼쪽 상단)
        Positioned(
          top: screenHeight * 0.02,
          left: screenWidth * 0.03,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(0),
            ),
            child: Text(
              "${userInfo['name']}",
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ),

        // 🔹 하트 아이콘 (체크 상태 변경)
        Positioned(
          top: screenHeight * 0.02,
          right: screenWidth * 0.03,
          child: GestureDetector(
            onTap: _togglePhotoUpdate, // ✅ 클릭 시 상태 토글
            child: CircleAvatar(
              radius: screenWidth * 0.04,
              backgroundColor: Colors.purple, // ✅ 하트 배경색 유지
              child: Icon(
                isPhotoUpdated ? Icons.favorite : Icons.favorite, // ✅ 체크 상태면 빨강 하트, 아니면 흰색 하트
                size: screenWidth * 0.05,
                color: isPhotoUpdated ? Colors.red : Colors.white, // ✅ 체크 상태에 따라 색상 변경
              ),
            ),
          ),
        ),
      ],
    );
  }






  Widget _buildUserDetails(BuildContext context, double screenWidth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 "기본 정보" 섹션
          _buildInfoSection(
            context,
            title: "기본 정보",
            editRoute: '/account',
            children: [
              _buildDetailRow(Icons.cake, "생년월일", userInfo['birthdate']),
              _buildDivider(),
              _buildDetailRow(Icons.phone, "전화번호", userInfo['phone']),
              _buildDivider(),
              _buildDetailRow(Icons.location_on, "주소", "${userInfo['address']} ${userInfo['detailed_address']}"),
            ],
          ),
          SizedBox(height: 30),

          // 🔹 "학력 정보" 섹션
          _buildInfoSection(
            context,
            title: "학력",
            editRoute: '/career_user_input_1',
            children: [
              _buildDetailRow(Icons.school, "최종 학력", userInfo['education']['degree']),
              _buildDivider(),
              _buildDetailRow(Icons.event, "상태", userInfo['education']['status']),
              _buildDivider(),
              _buildDetailRow(Icons.account_balance, "학교명", userInfo['education']['school']),
              _buildDivider(),
              _buildDetailRow(Icons.date_range, "기간", userInfo['education']['period']),
            ],
          ),
          SizedBox(height: 30),

          // 🔹 "경력 정보" 섹션
          _buildInfoSection(
            context,
            title: "경력",
            editRoute: '/career_user_input_2',
            children: [
              _buildDetailRow(Icons.work, "회사명", userInfo['career']['company']),
              _buildDivider(),
              _buildDetailRow(Icons.flag, "상태", userInfo['career']['status']),
              _buildDivider(),
              _buildDetailRow(Icons.access_time, "기간", userInfo['career']['period']),
            ],
          ),
          SizedBox(height: 30),

          // 🔹 "채용 조건" 섹션
          _buildInfoSection(
            context,
            title: "채용 조건",
            editRoute: '/career_user_input_2',
            children: [
              _buildDetailRow(Icons.assignment, "채용 형태", userInfo['recruitment']['type'].join(", ")),
              _buildDivider(),
              _buildDetailRow(Icons.location_on, "근무지", userInfo['recruitment']['location'].join(", ")),
              _buildDivider(),
              _buildDetailRow(Icons.work_outline, "직종", userInfo['recruitment']['job'].join(", ")),
              _buildDivider(),
              _buildDetailRow(Icons.timelapse, "최소 기간", "${userInfo['recruitment']['min_period']}개월"),
              _buildDivider(),
              _buildDetailRow(Icons.date_range, "출근 날짜", userInfo['recruitment']['start_date']),
              _buildDivider(),
              _buildDetailRow(Icons.monetization_on, "희망 연봉", "${userInfo['recruitment']['salary']}만원"),
            ],
          ),
          SizedBox(height: 30),

          // 🔹 "키워드" 섹션
          _buildInfoSection(
            context,
            title: "키워드",
            editRoute: '/career_user_input_3',
            children: [
              _buildDetailRow(Icons.code, "기술", userInfo['keywords']['skills'].join(", ")),
              _buildDivider(),
              _buildDetailRow(Icons.psychology, "MBTI", userInfo['keywords']['mbti'].join(", ")),
              _buildDivider(),
              _buildDetailRow(Icons.star, "강점", userInfo['keywords']['strengths'].join(", ")),
              _buildDivider(),
              _buildDetailRow(Icons.person_outline, "소개", userInfo['keywords']['introduction']),
            ],
          ),
          SizedBox(height: 50),
        ],
      ),
    );
  }

  // 🔹 프레임 스타일의 섹션 (아이콘 제거, 보라색 배경 + 흰색 글씨)
  Widget _buildInfoSection(BuildContext context, {required String title, required String editRoute, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(0),
        border: Border.all(color: Color(0xFF9B59B6), width: 1), // 보라색 테두리
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 섹션 헤더 (배경 보라색, 텍스트 흰색)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Color(0xFF9B59B6), // 보라색 배경
              borderRadius: BorderRadius.only(topLeft: Radius.circular(0), topRight: Radius.circular(0)), // 상단 둥근 모서리
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white, // 흰색 텍스트
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10),

          // 🔹 섹션 내 정보 항목들
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }


  // 🔹 구분선 추가
  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Divider(color: Color(0xFF9B59B6), thickness: 0.5),
    );
  }

  // 🔹 정보 항목 UI
  Widget _buildDetailRow(IconData icon, String label, String? value) {
    if (value == null || value.isEmpty) return SizedBox.shrink(); // null 값이면 UI에 표시 안함

    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Color(0xFFF5E1FF), // 연한 보라색 배경
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Color(0xFF9B59B6), size: 22),
        ),
        SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}


class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
