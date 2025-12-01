import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lottie/lottie.dart';

/// 안전한 네트워크 이미지 위젯
///
/// Image.network를 대체하여 캐싱, 로딩, 에러 처리를 자동으로 제공
class SafeNetworkImage extends StatelessWidget {
  const SafeNetworkImage({
    Key? key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.width,
    this.height,
    this.fadeInDuration = const Duration(milliseconds: 300),
    this.fadeOutDuration = const Duration(milliseconds: 100),
  }) : super(key: key);

  final String imageUrl;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final double? width;
  final double? height;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;

  @override
  Widget build(BuildContext context) {
    // 빈 URL 처리
    if (imageUrl.isEmpty) {
      return errorWidget ?? _defaultErrorWidget();
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: fadeInDuration,
      fadeOutDuration: fadeOutDuration,
      placeholder: (context, url) {
        return placeholder ?? _defaultPlaceholder();
      },
      errorWidget: (context, url, error) {
        return errorWidget ?? _defaultErrorWidget();
      },
    );
  }

  /// 기본 로딩 플레이스홀더
  Widget _defaultPlaceholder() {
    return Container(
      color: Colors.grey[300],
      child: Center(
        child: SizedBox(
          width: 40,
          height: 40,
          child: Lottie.asset(
            'assets/lottie/loading_ui.json',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  /// 기본 에러 위젯
  Widget _defaultErrorWidget() {
    return Container(
      color: Colors.grey[300],
      child: const Icon(
        Icons.image_not_supported,
        color: Colors.grey,
        size: 40,
      ),
    );
  }
}

/// 원형 프로필 이미지를 위한 SafeNetworkImage 확장
class SafeNetworkCircleAvatar extends StatelessWidget {
  const SafeNetworkCircleAvatar({
    Key? key,
    required this.imageUrl,
    this.radius = 50,
    this.backgroundColor,
    this.errorIcon,
    this.errorIconSize = 40,
  }) : super(key: key);

  final String imageUrl;
  final double radius;
  final Color? backgroundColor;
  final IconData? errorIcon;
  final double errorIconSize;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: backgroundColor ?? Colors.grey[300],
        child: Icon(
          errorIcon ?? Icons.person,
          size: errorIconSize,
          color: Colors.grey[600],
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      imageBuilder: (context, imageProvider) => CircleAvatar(
        radius: radius,
        backgroundImage: imageProvider,
        backgroundColor: backgroundColor,
      ),
      placeholder: (context, url) => CircleAvatar(
        radius: radius,
        backgroundColor: backgroundColor ?? Colors.grey[300],
        child: SizedBox(
          width: radius,
          height: radius,
          child: Lottie.asset(
            'assets/lottie/loading_ui.json',
            fit: BoxFit.contain,
          ),
        ),
      ),
      errorWidget: (context, url, error) => CircleAvatar(
        radius: radius,
        backgroundColor: backgroundColor ?? Colors.grey[300],
        child: Icon(
          errorIcon ?? Icons.person,
          size: errorIconSize,
          color: Colors.grey[600],
        ),
      ),
    );
  }
}
