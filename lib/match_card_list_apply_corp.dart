import 'package:flutter/material.dart';
import 'package:trustjob/match_card_corp.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';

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
    appliedUsers = widget.data.where((u) => u['hasApplied'] == true).toList()
      ..sort((a, b) {
        int sA = a['matchScore'] is int
            ? a['matchScore']
            : (a['matchScore']?['total'] ?? 0);
        int sB = b['matchScore'] is int
            ? b['matchScore']
            : (b['matchScore']?['total'] ?? 0);
        return sB.compareTo(sA);
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationBarNomalForm(title: widget.title),
          Expanded(
            child: Container(
              color: const Color(0xFFF5F5F5),
              padding: const EdgeInsets.all(10),
              child: appliedUsers.isNotEmpty
                  ? ListView.builder(
                      itemCount: appliedUsers.length,
                      itemBuilder: (context, index) {
                        final item = appliedUsers[index];
                        return _buildCard(context, item, index, index == 0);
                      },
                    )
                  : const Center(
                      child: Text("지원한 사용자가 없습니다.",
                          style: TextStyle(fontSize: 16, color: Colors.grey)),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
      BuildContext context, Map<String, dynamic> item, int index, bool isBest) {
    final int totalScore = item['matchScore'] is int
        ? item['matchScore']
        : (item['matchScore']?['total'] ?? 0);
    final String userName = item['userName'] ?? "이름 없음";
    final String? userImage = item['userImage'];
    final bool isLiked = item['isLiked'] ?? false;
    final bool hasApplied = item['hasApplied'] ?? false;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchUserCardFromCorp(
              userId: item['userId'].toString(),
              corpId: widget.corpId, // ← 여기!
              userData: item,
              matchScore: item['matchScore'] ?? {},
              currentIndex: index,
              isLiked: isLiked,
              summaryText: item['summary'] ?? 'AI 요약 없음',
              allUsers: appliedUsers,
              onLike: (bool liked) {
                setState(() => item['isLiked'] = liked);
              },
              item: {}, adType: '', viewerId: '',
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _titleRow(userName, totalScore, isBest, isLiked),
              const SizedBox(height: 10),
              _imageBox(userImage, hasApplied),
            ],
          ),
        ),
      ),
    );
  }

  Row _titleRow(String name, int score, bool isBest, bool liked) => Row(
        children: [
          if (isBest) _badge('BEST', Colors.red) else const SizedBox.shrink(),
          const SizedBox(width: 8),
          Expanded(
            child: Text(name,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black),
                overflow: TextOverflow.ellipsis),
          ),
          if (liked) const Icon(Icons.favorite, color: Colors.red, size: 20),
          const SizedBox(width: 5),
          _badge('$score점', Colors.black),
        ],
      );

  Container _badge(String txt, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(5)),
        child: Text(txt,
            style: const TextStyle(fontSize: 15, color: Colors.white)),
      );

  ClipRRect _imageBox(String? url, bool show) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: double.infinity,
          height: 180,
          child: show && url != null && url.isNotEmpty
              ? Image.network(url, fit: BoxFit.cover)
              : const Icon(Icons.business, size: 80, color: Colors.grey),
        ),
      );
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) =>
      Container(height: 30, color: Colors.white);
}
