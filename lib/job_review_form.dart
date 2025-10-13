import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class JobReviewFormPage extends StatefulWidget {
  final int matchId;
  final String currentUserType;
  const JobReviewFormPage({super.key, required this.matchId, required this.currentUserType});

  @override
  State<JobReviewFormPage> createState() => _JobReviewFormPageState();
}

class _JobReviewFormPageState extends State<JobReviewFormPage> {
  final TextEditingController _reviewController = TextEditingController();
  double _rating = 0;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('후기 작성'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: Padding(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('매칭 ID: ${widget.matchId}',
                style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
            SizedBox(height: 12.h),
            Row(
              children: List.generate(5, (index) {
                final value = index + 1;
                final isSelected = _rating >= value;
                return IconButton(
                  onPressed: () => setState(() => _rating = value.toDouble()),
                  icon: Icon(isSelected ? Icons.star : Icons.star_border,
                      color: Colors.amber, size: 28.sp),
                );
              }),
            ),
            TextField(
              controller: _reviewController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: '후기를 작성해 주세요',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.r)),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                child: Text(
                  '등록',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}


