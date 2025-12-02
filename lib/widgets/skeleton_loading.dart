import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// 공통 스켈레톤 로딩 UI 컴포넌트
/// 로딩 중인 페이지에 스켈레톤 UI와 함께 CircularProgressIndicator를 표시합니다.
class SkeletonLoading extends StatefulWidget {
  /// 스켈레톤 UI 타입
  final SkeletonType type;

  /// 배경색 (기본값: 흰색)
  final Color backgroundColor;

  /// CircularProgressIndicator 표시 여부
  final bool showIndicator;

  /// 커스텀 스켈레톤 빌더 (type이 custom일 때 사용)
  final Widget Function(Animation<double> animation)? customBuilder;

  const SkeletonLoading({
    Key? key,
    this.type = SkeletonType.card,
    this.backgroundColor = Colors.white,
    this.showIndicator = true,
    this.customBuilder,
  }) : super(key: key);

  @override
  State<SkeletonLoading> createState() => _SkeletonLoadingState();
}

class _SkeletonLoadingState extends State<SkeletonLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: widget.backgroundColor,
      child: Stack(
        children: [
          // 스켈레톤 UI
          _buildSkeletonContent(),

          // Lottie 로딩 애니메이션 오버레이
          if (widget.showIndicator)
            Positioned.fill(
              child: Center(
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: Lottie.asset(
                    'assets/lottie/loading_ui.json',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSkeletonContent() {
    switch (widget.type) {
      case SkeletonType.card:
        return _buildCardSkeleton();
      case SkeletonType.profile:
        return _buildProfileSkeleton();
      case SkeletonType.list:
        return _buildListSkeleton();
      case SkeletonType.detail:
        return _buildDetailSkeleton();
      case SkeletonType.custom:
        return widget.customBuilder?.call(_shimmerAnimation) ?? const SizedBox();
    }
  }

  /// 카드 형태 스켈레톤 (매칭 카드 등)
  Widget _buildCardSkeleton() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 60),
            // 카드 스켈레톤
            _buildShimmerBox(
              width: double.infinity,
              height: 400,
              borderRadius: 24,
            ),
            const SizedBox(height: 24),
            // 하단 정보 스켈레톤
            _buildShimmerBox(width: double.infinity, height: 120),
            const SizedBox(height: 16),
            _buildShimmerBox(width: double.infinity, height: 80),
          ],
        ),
      ),
    );
  }

  /// 프로필 형태 스켈레톤
  Widget _buildProfileSkeleton() {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        children: [
          // 프로필 이미지 영역
          _buildShimmerBox(
            width: screenWidth,
            height: screenHeight * 0.35,
          ),
          const SizedBox(height: 20),
          // 정보 섹션들
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: List.generate(
                4,
                (index) => Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: _buildInfoSectionSkeleton(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 리스트 형태 스켈레톤
  Widget _buildListSkeleton() {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: _buildListItemSkeleton(),
      ),
    );
  }

  /// 상세 페이지 스켈레톤
  Widget _buildDetailSkeleton() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더 이미지
          _buildShimmerBox(
            width: double.infinity,
            height: 250,
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildShimmerBox(width: 200, height: 28),
                const SizedBox(height: 8),
                _buildShimmerBox(width: 150, height: 18),
                const SizedBox(height: 24),
                _buildShimmerBox(width: double.infinity, height: 100),
                const SizedBox(height: 16),
                _buildShimmerBox(width: double.infinity, height: 100),
                const SizedBox(height: 16),
                _buildShimmerBox(width: double.infinity, height: 60),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 정보 섹션 스켈레톤
  Widget _buildInfoSectionSkeleton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 섹션 헤더
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildShimmerBox(width: 100, height: 20),
              _buildShimmerBox(width: 32, height: 32, borderRadius: 16),
            ],
          ),
          const SizedBox(height: 16),
          // 상세 행들
          ...List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildDetailRowSkeleton(),
            ),
          ),
        ],
      ),
    );
  }

  /// 상세 행 스켈레톤
  Widget _buildDetailRowSkeleton() {
    return Row(
      children: [
        _buildShimmerBox(width: 44, height: 44, borderRadius: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildShimmerBox(width: 80, height: 16),
              const SizedBox(height: 4),
              _buildShimmerBox(width: 150, height: 14),
            ],
          ),
        ),
      ],
    );
  }

  /// 리스트 아이템 스켈레톤
  Widget _buildListItemSkeleton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          _buildShimmerBox(width: 60, height: 60, borderRadius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildShimmerBox(width: double.infinity, height: 18),
                const SizedBox(height: 8),
                _buildShimmerBox(width: 120, height: 14),
                const SizedBox(height: 4),
                _buildShimmerBox(width: 80, height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Shimmer 효과가 있는 스켈레톤 박스
  Widget _buildShimmerBox({
    required double width,
    required double height,
    double borderRadius = 4,
  }) {
    return AnimatedBuilder(
      animation: _shimmerAnimation,
      builder: (context, child) {
        final value = _shimmerAnimation.value;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                (value - 0.3).clamp(0.0, 1.0),
                value.clamp(0.0, 1.0),
                (value + 0.3).clamp(0.0, 1.0),
              ],
              colors: [
                Colors.grey[300]!,
                Colors.grey[100]!,
                Colors.grey[300]!,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 스켈레톤 UI 타입
enum SkeletonType {
  /// 카드 형태 (매칭 카드 등)
  card,
  /// 프로필 형태
  profile,
  /// 리스트 형태
  list,
  /// 상세 페이지 형태
  detail,
  /// 커스텀
  custom,
}

/// 개별 스켈레톤 박스 위젯
class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final Color? baseColor;
  final Color? highlightColor;

  const ShimmerBox({
    Key? key,
    required this.width,
    required this.height,
    this.borderRadius = 4,
    this.baseColor,
    this.highlightColor,
  }) : super(key: key);

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final value = _animation.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                (value - 0.3).clamp(0.0, 1.0),
                value.clamp(0.0, 1.0),
                (value + 0.3).clamp(0.0, 1.0),
              ],
              colors: [
                widget.baseColor ?? Colors.grey[300]!,
                widget.highlightColor ?? Colors.grey[100]!,
                widget.baseColor ?? Colors.grey[300]!,
              ],
            ),
          ),
        );
      },
    );
  }
}
