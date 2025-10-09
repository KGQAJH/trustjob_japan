import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';
import 'package:trustjob/match_card_corp.dart';

import 'string_list_parser.dart';

class MatchCardAllListApplyCorp extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> data;
  final String corpId;

  const MatchCardAllListApplyCorp({
    Key? key,
    required this.title,
    required this.data,
    required this.corpId,
  }) : super(key: key);

  @override
  State<MatchCardAllListApplyCorp> createState() =>
      _MatchCardAllListApplyCorpState();
}

class _MatchCardAllListApplyCorpState extends State<MatchCardAllListApplyCorp> {
  late List<Map<String, dynamic>> appliedUsers;

  @override
  void initState() {
    super.initState();
    _buildApplied();
  }

  void _buildApplied() {
    appliedUsers = widget.data
        .where((user) => user['hasApplied'] == true)
        .toList()
      ..sort((a, b) {
        final int scoreA = a['matchScore'] is int
            ? a['matchScore'] as int
            : (a['matchScore']?['total'] ?? 0) as int;
        final int scoreB = b['matchScore'] is int
            ? b['matchScore'] as int
            : (b['matchScore']?['total'] ?? 0) as int;
        return scoreB.compareTo(scoreA);
      });
  }

  String _ageFrom(dynamic birthdate) {
    if (birthdate == null) return '';
    final String raw = birthdate.toString();
    if (raw.isEmpty) return '';
    try {
      final parsed = DateTime.parse(raw);
      final now = DateTime.now();
      var age = now.year - parsed.year;
      if (now.month < parsed.month ||
          (now.month == parsed.month && now.day < parsed.day)) {
        age--;
      }
      if (age <= 0) {
        return '';
      }
      return age.toString() + '세';
    } catch (_) {
      return '';
    }
  }

  String _shortRegion(String full) {
    final trimmed = full.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return parts[0] + ' ' + parts[1];
    }
    return trimmed;
  }

  bool _isExperienced(String careerText, int? careerCount) {
    if (careerCount != null && careerCount > 0) return true;
    final lower = careerText.toLowerCase();
    return lower.contains('경력') || lower.contains('유경험');
  }

  String _condense(String text, {int maxChars = 32}) {
    final trimmed = text.trim();
    if (trimmed.length <= maxChars) return trimmed;
    return trimmed.substring(0, maxChars - 1) + '…';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationBarNomalForm(title: widget.title),
          Expanded(
            child: Container(
              color: const Color(0xFFF5F5F5),
              child: appliedUsers.isNotEmpty
                  ? ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(top: 18.h, bottom: 40.h),
                      itemCount: appliedUsers.length,
                      itemBuilder: (context, index) {
                        final item = appliedUsers[index];
                        return _buildCard(context, item, index, index == 0);
                      },
                    )
                  : const Center(
                      child: Text(
                        '지원한 인재가 없습니다.',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    bool isBest,
  ) {
    final int totalScore = item['matchScore'] is int
        ? item['matchScore'] as int
        : (item['matchScore']?['total'] ?? 0) as int;
    final String userName =
        (item['userName'] ?? item['userName1'] ?? '이름 미확인').toString();
    final String? userImage = item['userImage']?.toString();
    final bool isLiked = item['isLiked'] ?? false;
    final bool hasApplied = item['hasApplied'] ?? false;
    final String summary = (item['summary'] ?? '').toString();

    final String ageLabel = _ageFrom(item['birthdate']);
    final String region = _shortRegion((item['address'] ?? '').toString());
    final List<String> jobs = parseStringList(item['userJobs']);
    final String userJobs = jobs.join(', ');
    final String workTypes = (item['userWorkTypes'] ?? '').toString();
    final String careerText = (item['career'] ?? '').toString();
    final dynamic rawCareerCount = item['careerCount'];
    final int? careerCount =
        rawCareerCount is num ? rawCareerCount.toInt() : null;
    final bool hasCareerInfo = careerText.trim().isNotEmpty || careerCount != null;
    final bool experienced = _isExperienced(careerText, careerCount);

    final List<String> infoTexts = <String>[];
    if (ageLabel.isNotEmpty) infoTexts.add('나이: ' + ageLabel);
    if (region.isNotEmpty) infoTexts.add('지역: ' + region);
    if (userJobs.trim().isNotEmpty) infoTexts.add('희망 직무: ' + userJobs);
    if (workTypes.trim().isNotEmpty) infoTexts.add('근무 형태: ' + workTypes);
    if (hasCareerInfo) {
      infoTexts.add('경력: ' + (experienced ? '경력 있음' : '신입'));
    }

    final String primaryDetail = summary.trim().isNotEmpty
        ? summary.trim()
        : (userJobs.trim().isNotEmpty
            ? userJobs
            : '프로필 상세 정보를 확인해 보세요.');
    final String condensedPrimary = _condense(primaryDetail, maxChars: 34);

    final borderRadius = BorderRadius.circular(28.r);
    final textShadows = [
      Shadow(
        color: Colors.black.withOpacity(0.4),
        offset: Offset(0, 1.h),
        blurRadius: 6.r,
      ),
      Shadow(
        color: Colors.black.withOpacity(0.2),
        offset: Offset(0, 2.h),
        blurRadius: 10.r,
      ),
    ];

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardFromCorp(
              userId: item['userId'].toString(),
              corpId: widget.corpId,
              userData: item,
              matchScore: item['matchScore'] ?? {},
              currentIndex: index,
              isLiked: isLiked,
              summaryText:
                  summary.isNotEmpty ? summary : 'AI 요약이 없습니다.',
              allUsers: appliedUsers,
              onLike: (bool liked) {
                setState(() => item['isLiked'] = liked);
              },
              item: const {},
              adType: '',
              viewerId: '',
            ),
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: SizedBox(
          height: 260.h,
          child: ClipRRect(
            borderRadius: borderRadius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _ApplicantCardBackground(imageUrl: userImage),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.05),
                        Colors.black.withOpacity(0.25),
                        Colors.black.withOpacity(0.5),
                      ],
                    ),
                  ),
                ),
                if (isBest || isLiked)
                  Positioned(
                    top: 24.h,
                    left: 24.w,
                    child: Row(
                      children: [
                        if (isBest)
                          const _RibbonBadge(
                            label: 'BEST',
                            color: Color(0xFFE53935),
                          ),
                        if (isBest && isLiked) SizedBox(width: 8.w),
                        if (isLiked)
                          Container(
                            padding: EdgeInsets.all(6.r),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.35),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.favorite,
                              size: 18.sp,
                              color: Colors.pinkAccent,
                            ),
                          ),
                      ],
                    ),
                  ),
                Positioned(
                  top: 24.h,
                  right: 24.w,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _ApplicantStatusBadge(
                        label: '매칭 ' + totalScore.toString() + '점',
                      ),
                      if (hasApplied) ...[
                        SizedBox(height: 8.h),
                        const _ApplicantStatusBadge(
                          label: '지원 완료',
                          emphasized: true,
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  left: 24.w,
                  right: 24.w,
                  bottom: 32.h,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        userName.isEmpty ? '이름 미확인' : userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 26.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontFamily: 'NotoSansKR',
                          shadows: textShadows,
                        ),
                      ),
                      if (infoTexts.isNotEmpty) ...[
                        SizedBox(height: 16.h),
                        ...infoTexts.map(
                          (text) => Padding(
                            padding: EdgeInsets.only(top: 6.h),
                            child: Text(
                              text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                fontFamily: 'NotoSansKR',
                                shadows: textShadows,
                              ),
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: 26.h),
                      Row(
                        children: [
                          Expanded(
                            child: _PrimaryActionChip(
                              icon: Icons.person_search,
                              label: condensedPrimary,
                            ),
                          ),
                          SizedBox(width: 20.w),
                          const _MagnifierButton(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonBadge extends StatelessWidget {
  const _RibbonBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withOpacity(0.9),
        borderRadius: BorderRadius.circular(999.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12.r,
            offset: Offset(0, 6.h),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          fontFamily: 'NotoSansKR',
        ),
      ),
    );
  }
}

class _ApplicantStatusBadge extends StatelessWidget {
  const _ApplicantStatusBadge({required this.label, this.emphasized = false});

  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final Color background = emphasized
        ? Colors.white.withOpacity(0.95)
        : Colors.black.withOpacity(0.55);
    final Color textColor = emphasized ? Colors.black87 : Colors.white;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999.r),
        border: emphasized
            ? Border.all(color: const Color(0xFF34D399), width: 1.2)
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
          color: textColor,
          fontFamily: 'NotoSansKR',
        ),
      ),
    );
  }
}

class _ApplicantCardBackground extends StatelessWidget {
  const _ApplicantCardBackground({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      return Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(color: Colors.black12);
        },
        errorBuilder: (_, __, ___) => Image.asset(
          'assets/icon_img/match/no_img_user.png',
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      'assets/icon_img/match/no_img_user.png',
      fit: BoxFit.cover,
    );
  }
}

class _PrimaryActionChip extends StatelessWidget {
  const _PrimaryActionChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: Colors.white.withOpacity(0.35), width: 1),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 20.sp,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MagnifierButton extends StatelessWidget {
  const _MagnifierButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB(77, 0, 0, 0),
            blurRadius: 20,
            offset: Offset(0, 0),
          ),
        ],
      ),
      child: Icon(
        Icons.search,
        color: Colors.white,
        size: 32.sp,
      ),
    );
  }
}
