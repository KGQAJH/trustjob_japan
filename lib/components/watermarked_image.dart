import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// 워터마크가 있는 네트워크 이미지 위젯
/// 유저 및 기업 프로필 이미지에 '사잇' 워터마크를 표시합니다.
class WatermarkedNetworkImage extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final String watermarkText;
  final double watermarkOpacity;
  final double watermarkFontSize;
  final Color watermarkColor;
  final Widget? placeholder;
  final Widget? errorWidget;
  final double? width;
  final double? height;

  const WatermarkedNetworkImage({
    Key? key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.watermarkText = '사잇',
    this.watermarkOpacity = 0.3,
    this.watermarkFontSize = 24,
    this.watermarkColor = Colors.white,
    this.placeholder,
    this.errorWidget,
    this.width,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      final errorContent = errorWidget ??
          Container(
            color: Colors.grey[300],
            child: const Icon(Icons.person, size: 50, color: Colors.grey),
          );

      if (width != null || height != null) {
        return SizedBox(
          width: width,
          height: height,
          child: errorContent,
        );
      }
      return errorContent;
    }

    final stackWidget = Stack(
      fit: StackFit.expand,
      children: [
        // 메인 이미지
        CachedNetworkImage(
          imageUrl: imageUrl!,
          fit: fit,
          width: width,
          height: height,
          placeholder: (context, url) =>
              placeholder ??
              _ShimmerWidget(),
          errorWidget: (context, url, error) =>
              errorWidget ??
              Container(
                color: Colors.grey[300],
                child: const Icon(Icons.person, size: 50, color: Colors.grey),
              ),
        ),
        // 워터마크 오버레이 (타일 형식으로 반복)
        Positioned.fill(
          child: Opacity(
            opacity: watermarkOpacity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 워터마크 간격 설정 (간격을 2배로 늘려 개수를 절반으로 줄임)
                final spacing = watermarkFontSize * 6;
                final rows = (constraints.maxHeight / spacing).ceil() + 1;
                final cols = (constraints.maxWidth / spacing).ceil() + 1;

                return Stack(
                  children: [
                    for (int row = 0; row < rows; row++)
                      for (int col = 0; col < cols; col++)
                        Positioned(
                          left: col * spacing - spacing / 2,
                          top: row * spacing - spacing / 2,
                          child: Transform.rotate(
                            angle: -0.3, // 약간 기울임 (약 -17도)
                            child: Text(
                              watermarkText,
                              style: TextStyle(
                                fontSize: watermarkFontSize,
                                fontWeight: FontWeight.bold,
                                color: watermarkColor,
                                shadows: [
                                  Shadow(
                                    offset: const Offset(1, 1),
                                    blurRadius: 3,
                                    color: Colors.black.withOpacity(0.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );

    if (width != null || height != null) {
      return SizedBox(
        width: width,
        height: height,
        child: stackWidget,
      );
    }

    return stackWidget;
  }
}

/// CircleAvatar 형태의 워터마크 이미지
class WatermarkedCircleAvatar extends StatelessWidget {
  final String? imageUrl;
  final double radius;
  final String watermarkText;
  final double watermarkOpacity;
  final Color watermarkColor;

  const WatermarkedCircleAvatar({
    Key? key,
    required this.imageUrl,
    this.radius = 40,
    this.watermarkText = '사잇',
    this.watermarkOpacity = 0.3,
    this.watermarkColor = Colors.white,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: WatermarkedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          watermarkText: watermarkText,
          watermarkOpacity: watermarkOpacity,
          watermarkFontSize: radius * 0.8,
          watermarkColor: watermarkColor,
        ),
      ),
    );
  }
}

/// Shimmer 애니메이션을 위한 StatefulWidget
class _ShimmerWidget extends StatefulWidget {
  @override
  _ShimmerWidgetState createState() => _ShimmerWidgetState();
}

class _ShimmerWidgetState extends State<_ShimmerWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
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
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
              colors: [
                Colors.grey[300]!,
                Colors.grey[200]!,
                Colors.grey[300]!,
              ],
            ),
          ),
        );
      },
    );
  }
}
