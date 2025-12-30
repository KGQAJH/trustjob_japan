import 'dart:io';
import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// ========================================================================
/// 동양 관상학 기반 얼굴 분석 시스템
/// - 마의상법(麻衣相法)의 전통적 해석을 현대적으로 재구성
/// - 얼굴 삼정(三停): 상정(이마), 중정(코), 하정(턱)
/// - 눈은 심상(心相)으로 전체 관상의 50%를 차지 (한국 관상학 기준)
/// ========================================================================

/// (A) 관상 점수 계산 함수 (단일 Face) - 동양 관상학 기반
Map<String, dynamic> calculateFortuneScore(Face face) {
  // 7개 항목 분석: 얼굴형, 눈(심상), 코(재물궁), 입(복록궁), 이마(부모궁), 대칭성, 인상
  double faceShapeScore = _calcFaceShapeScore(face);
  double eyesScore = _calcEyesScore(face);
  double noseScore = _calcNoseScore(face);
  double lipsScore = _calcLipsScore(face);
  double foreheadScore = _calcForeheadScore(face);
  double symmetryScore = _calcSymmetryScore(face);
  double impressionScore = _calcImpressionScore(face);

  // 가중치 적용 (총 100점) - 한국 관상학 기준 눈 비중 50%
  // 눈(50%) + 코(15%) + 입술(10%) + 이마(10%) + 얼굴형(8%) + 대칭성(5%) + 인상(2%)
  double totalScore = (eyesScore * 0.50) +
      (noseScore * 0.15) +
      (lipsScore * 0.10) +
      (foreheadScore * 0.10) +
      (faceShapeScore * 0.08) +
      (symmetryScore * 0.05) +
      (impressionScore * 0.02);

  // 0~100 범위로 정규화
  totalScore = (totalScore * 100).clamp(0.0, 100.0);

  final int finalScore = totalScore.round();

  // 관상학 기반 분석 생성
  final fortuneAnalysis = _getFortuneAnalysis(
    face,
    finalScore,
    eyesScore: eyesScore,
    noseScore: noseScore,
    lipsScore: lipsScore,
    foreheadScore: foreheadScore,
    symmetryScore: symmetryScore,
  );

  final comment = getWorkplaceCompatibilityMessage(finalScore);

  return {
    'faceShapeScore': (faceShapeScore * 8).round(),
    'eyesScore': (eyesScore * 50).round(),
    'noseScore': (noseScore * 15).round(),
    'lipsScore': (lipsScore * 10).round(),
    'foreheadScore': (foreheadScore * 10).round(),
    'symmetryScore': (symmetryScore * 5).round(),
    'impressionScore': (impressionScore * 2).round(),
    'totalScore': finalScore,
    'comment': comment,
    'detailAnalysis': fortuneAnalysis,
  };
}

/// (B) 단일 얼굴 감지 후 점수만 반환
Future<int?> detectFaceOneShot({
  required File imageFile,
  required FaceDetector faceDetector,
}) async {
  try {
    final inputImage = InputImage.fromFile(imageFile);
    final faces = await faceDetector.processImage(inputImage);
    if (faces.isEmpty) {
      return null;
    }
    final face = faces.first;
    final result = calculateFortuneScore(face);
    return result['totalScore'] as int;
  } catch (e) {
    return null;
  }
}

/// (C) N회 반복 → 평균 점수 및 최고 점수 계산
Future<Map<String, dynamic>?> detectFacesMultipleTimes({
  required File imageFile,
  required FaceDetector faceDetector,
  required int times,
}) async {
  List<int> scores = [];
  Face? bestFace;
  int? bestScore;

  for (int i = 0; i < times; i++) {
    final inputImage = InputImage.fromFile(imageFile);
    final faces = await faceDetector.processImage(inputImage);
    if (faces.isNotEmpty) {
      final face = faces.first;
      final result = calculateFortuneScore(face);
      final score = result['totalScore'] as int;
      scores.add(score);

      if (bestFace == null || score > (bestScore ?? -1)) {
        bestFace = face;
        bestScore = score;
      }
    }
  }

  if (scores.isEmpty) {
    return null;
  }

  final sum = scores.reduce((a, b) => a + b);
  final avg = sum / scores.length;
  final avgScore = avg.round();

  final avgComment = getWorkplaceCompatibilityMessage(avgScore);

  int? best = bestScore;
  String? bestComment;
  if (best != null) {
    bestComment = getWorkplaceCompatibilityMessage(best);
  }

  return {
    'averageScore': avgScore,
    'averageComment': avgComment,
    'bestScore': best,
    'bestComment': bestComment,
  };
}

//---------------------- 관상학 기반 내부 계산 로직들 ----------------------//

/// 얼굴형 점수 (0.0 ~ 1.0) - 동양인 기준
double _calcFaceShapeScore(Face face) {
  final box = face.boundingBox;
  final width = box.width;
  final height = box.height;

  // 동양인 이상적 얼굴 비율: 1:1.3 (황금비율에 가까움)
  final ratio = height / width;
  final idealRatio = 1.3;
  final diff = (ratio - idealRatio).abs();

  double score = 1.0 - (diff / 0.4);
  return score.clamp(0.0, 1.0);
}

/// 눈 점수 (0.0 ~ 1.0) - 심상(心相) 분석
/// 관상학에서 눈은 '감찰관'으로 전체 운의 50%를 차지
double _calcEyesScore(Face face) {
  final leftContour = face.contours[FaceContourType.leftEye];
  final rightContour = face.contours[FaceContourType.rightEye];

  if (leftContour == null || rightContour == null) return 0.5;

  final leftPoints = leftContour.points;
  final rightPoints = rightContour.points;

  if (leftPoints.isEmpty || rightPoints.isEmpty) return 0.5;

  double leftWidth = _getContourWidth(leftPoints);
  double rightWidth = _getContourWidth(rightPoints);
  double leftHeight = _getContourHeight(leftPoints);
  double rightHeight = _getContourHeight(rightPoints);

  // 좌우 대칭성 (좋은 눈: 좌우 크기가 같음)
  double widthSymmetry = 1.0 - ((leftWidth - rightWidth).abs() / max(leftWidth, rightWidth)).clamp(0.0, 1.0);
  double heightSymmetry = 1.0 - ((leftHeight - rightHeight).abs() / max(leftHeight, rightHeight)).clamp(0.0, 1.0);

  // 눈 비율 (세로/가로) - 봉황눈(가늘고 긴)~큰눈 모두 긍정적 평가
  double leftRatio = leftHeight / leftWidth;
  double rightRatio = rightHeight / rightWidth;
  double avgRatio = (leftRatio + rightRatio) / 2;

  // 0.25~0.5 사이가 이상적 (봉황눈~사자눈 범위)
  double ratioScore;
  if (avgRatio >= 0.25 && avgRatio <= 0.5) {
    ratioScore = 1.0;
  } else if (avgRatio < 0.25) {
    ratioScore = 0.7 + (avgRatio / 0.25) * 0.3; // 가는 눈도 긍정적
  } else {
    ratioScore = 1.0 - ((avgRatio - 0.5) / 0.3).clamp(0.0, 0.3);
  }

  // 흑백 분명도 (눈동자 위치) - ML Kit에서 직접 측정 불가하므로 대칭성으로 대체
  double clarityScore = (widthSymmetry + heightSymmetry) / 2;

  // 종합 점수
  double score = (clarityScore * 0.4) + (ratioScore * 0.4) + (widthSymmetry * 0.2);
  return score.clamp(0.0, 1.0);
}

/// 코 점수 (0.0 ~ 1.0) - 재물궁(財物宮) 분석
/// 관상학: 코는 자신을 상징, 준두(콧망울)가 풍성하면 재복이 좋음
double _calcNoseScore(Face face) {
  final nose = face.landmarks[FaceLandmarkType.noseBase];
  if (nose == null) return 0.5;

  final box = face.boundingBox;
  final centerX = box.left + box.width / 2;

  // 코가 얼굴 중앙에 바르게 위치 (휜 코는 경제적 부침이 심함)
  final dx = (nose.position.x - centerX).abs();
  final maxDeviation = box.width * 0.08;
  double centerScore = 1.0 - (dx / maxDeviation).clamp(0.0, 1.0);

  // 코 위치 (얼굴의 60% 위치 = 중정의 중심)
  final noseY = nose.position.y - box.top;
  final faceHeight = box.height;
  final idealNosePosition = faceHeight * 0.6;
  final positionDiff = (noseY - idealNosePosition).abs();
  double positionScore = 1.0 - (positionDiff / (faceHeight * 0.15)).clamp(0.0, 1.0);

  // 콧구멍 노출도 (들창코 판별) - noseBase Y 위치로 추정
  // 코끝이 너무 위에 있으면 들창코 (재물이 새는 상)
  double nostrilScore = 1.0;
  if (noseY < faceHeight * 0.55) {
    nostrilScore = 0.7; // 들창코 경향
  }

  double score = (centerScore * 0.4) + (positionScore * 0.3) + (nostrilScore * 0.3);
  return score.clamp(0.0, 1.0);
}

/// 입술 점수 (0.0 ~ 1.0) - 복록궁(福祿宮) 분석
/// 관상학: 입은 가정을 상징, 도톰하고 입꼬리가 올라간 입이 좋음
double _calcLipsScore(Face face) {
  final upperLip = face.contours[FaceContourType.upperLipTop];
  final lowerLip = face.contours[FaceContourType.lowerLipBottom];

  if (upperLip == null || lowerLip == null) return 0.5;

  final upperPoints = upperLip.points;
  final lowerPoints = lowerLip.points;

  if (upperPoints.isEmpty || lowerPoints.isEmpty) return 0.5;

  // 입술 너비 (큰 입: 포용력, 리더십, 상술)
  double lipWidth = _getContourWidth([...upperPoints, ...lowerPoints]);
  final box = face.boundingBox;
  double widthRatio = lipWidth / box.width;

  // 이상적 비율: 0.4~0.5 (적당히 큰 입)
  double widthScore;
  if (widthRatio >= 0.4 && widthRatio <= 0.55) {
    widthScore = 1.0;
  } else if (widthRatio < 0.4) {
    widthScore = 0.6 + (widthRatio / 0.4) * 0.4;
  } else {
    widthScore = 1.0 - ((widthRatio - 0.55) / 0.2).clamp(0.0, 0.3);
  }

  // 입술 두께 추정 (도톰한 입술: 정이 많고 성실함)
  double upperHeight = _getContourHeight(upperPoints);
  double lowerHeight = _getContourHeight(lowerPoints);
  double thicknessRatio = (upperHeight + lowerHeight) / box.height;
  double thicknessScore = (thicknessRatio / 0.15).clamp(0.0, 1.0);

  // 입꼬리 방향 추정 (올라간 입꼬리: 긍정적, 출세운)
  double mouthCornerScore = 0.7; // 기본값
  if (upperPoints.length >= 2) {
    int firstY = upperPoints.first.y;
    int lastY = upperPoints.last.y;
    int midIdx = upperPoints.length ~/ 2;
    int midY = upperPoints[midIdx].y;

    // 양 끝이 중간보다 위에 있으면 올라간 입꼬리
    if ((firstY < midY + 2) && (lastY < midY + 2)) {
      mouthCornerScore = 1.0;
    } else if ((firstY > midY + 5) || (lastY > midY + 5)) {
      mouthCornerScore = 0.5; // 처진 입꼬리
    }
  }

  double score = (widthScore * 0.35) + (thicknessScore * 0.35) + (mouthCornerScore * 0.3);
  return score.clamp(0.0, 1.0);
}

/// 이마 비율 점수 (0.0 ~ 1.0) - 부모궁(父母宮) / 상정(上停) 분석
/// 관상학: 이마는 하늘을 상징, 넓고 볼록하면 머리가 좋고 초년운이 좋음
double _calcForeheadScore(Face face) {
  final box = face.boundingBox;

  final leftEye = face.landmarks[FaceLandmarkType.leftEye];
  final rightEye = face.landmarks[FaceLandmarkType.rightEye];

  if (leftEye == null || rightEye == null) return 0.5;

  double eyeY = (leftEye.position.y + rightEye.position.y) / 2;
  double foreheadHeight = eyeY - box.top;
  double foreheadRatio = foreheadHeight / box.height;

  // 삼정(三停) 기준: 이마는 얼굴의 약 1/3 (0.30~0.36)
  // 넓은 이마: 머리가 좋고 재치가 넘침
  double score;
  if (foreheadRatio >= 0.30 && foreheadRatio <= 0.38) {
    score = 1.0;
  } else if (foreheadRatio < 0.30) {
    // 좁은 이마: 자기중심적, 주변과 충돌
    score = 0.5 + (foreheadRatio / 0.30) * 0.5;
  } else {
    // 너무 넓은 이마
    score = 1.0 - ((foreheadRatio - 0.38) / 0.15).clamp(0.0, 0.3);
  }

  return score.clamp(0.0, 1.0);
}

/// 전체 대칭성 점수 (0.0 ~ 1.0)
/// 관상학: 좌우 대칭이 좋을수록 좋은 관상
double _calcSymmetryScore(Face face) {
  final leftEye = face.landmarks[FaceLandmarkType.leftEye];
  final rightEye = face.landmarks[FaceLandmarkType.rightEye];
  final leftCheek = face.landmarks[FaceLandmarkType.leftCheek];
  final rightCheek = face.landmarks[FaceLandmarkType.rightCheek];
  final nose = face.landmarks[FaceLandmarkType.noseBase];

  if (leftEye == null || rightEye == null || nose == null) return 0.5;

  final box = face.boundingBox;
  final centerX = box.left + box.width / 2;

  // 눈 대칭
  double leftEyeDist = (leftEye.position.x - centerX).abs();
  double rightEyeDist = (rightEye.position.x - centerX).abs();
  double eyeSymmetry = 1.0 - ((leftEyeDist - rightEyeDist).abs() / box.width * 2.5).clamp(0.0, 1.0);

  // 볼 대칭
  double cheekSymmetry = 0.5;
  if (leftCheek != null && rightCheek != null) {
    double leftCheekDist = (leftCheek.position.x - centerX).abs();
    double rightCheekDist = (rightCheek.position.x - centerX).abs();
    cheekSymmetry = 1.0 - ((leftCheekDist - rightCheekDist).abs() / box.width * 2.5).clamp(0.0, 1.0);
  }

  // 코 중앙 정렬
  double noseCenter = 1.0 - ((nose.position.x - centerX).abs() / (box.width * 0.1)).clamp(0.0, 1.0);

  double score = (eyeSymmetry * 0.45) + (cheekSymmetry * 0.25) + (noseCenter * 0.3);
  return score.clamp(0.0, 1.0);
}

/// 전체 인상 점수 (0.0 ~ 1.0) - 표정, 각도
double _calcImpressionScore(Face face) {
  double score = 0.5;

  // 정면 각도
  if (face.headEulerAngleY != null) {
    double yAngle = face.headEulerAngleY!.abs();
    score += (1.0 - (yAngle / 25).clamp(0.0, 1.0)) * 0.3;
  }

  if (face.headEulerAngleZ != null) {
    double zAngle = face.headEulerAngleZ!.abs();
    score += (1.0 - (zAngle / 15).clamp(0.0, 1.0)) * 0.2;
  }

  // 미소 (밝은 표정: 긍정적 기운)
  if (face.smilingProbability != null) {
    score += face.smilingProbability! * 0.3;
  }

  return score.clamp(0.0, 1.0);
}

//---------------------- 유틸리티 함수들 ----------------------//

double _getContourWidth(List<Point<int>> points) {
  if (points.isEmpty) return 0;
  int minX = points.first.x;
  int maxX = points.first.x;
  for (var p in points) {
    if (p.x < minX) minX = p.x;
    if (p.x > maxX) maxX = p.x;
  }
  return (maxX - minX).toDouble();
}

double _getContourHeight(List<Point<int>> points) {
  if (points.isEmpty) return 0;
  int minY = points.first.y;
  int maxY = points.first.y;
  for (var p in points) {
    if (p.y < minY) minY = p.y;
    if (p.y > maxY) maxY = p.y;
  }
  return (maxY - minY).toDouble();
}

//---------------------- 관상학 기반 눈 타입 분류 ----------------------//

/// 눈 관상 타입 반환 (동양 관상학 기반)
String _getEyeFortuneType(double eyeRatio, double symmetryScore) {
  // 눈 비율과 대칭성으로 관상 유형 결정
  if (eyeRatio < 0.28 && symmetryScore > 0.7) {
    return "봉황안(鳳眼)"; // 가늘고 길며 흑백이 분명 - 최고 길상
  } else if (eyeRatio < 0.30 && symmetryScore > 0.6) {
    return "용안(龍眼)"; // 길게 찢어지고 맑음 - 극귀한 눈
  } else if (eyeRatio > 0.45 && symmetryScore > 0.65) {
    return "사자안(獅眼)"; // 크고 위엄 있음 - 부귀, 호탕
  } else if (eyeRatio > 0.40 && symmetryScore > 0.6) {
    return "우안(牛眼)"; // 크고 둥글며 온화 - 인복, 장수
  } else if (eyeRatio >= 0.32 && eyeRatio <= 0.40) {
    return "청수안(淸秀眼)"; // 맑고 또렷함 - 지혜, 성실
  } else if (eyeRatio < 0.25) {
    return "세안(細眼)"; // 가는 눈 - 사려 깊음, 신중
  } else {
    return "정안(正眼)"; // 표준형 - 안정, 균형
  }
}

/// 눈 관상 해석 메시지
String _getEyeFortuneMessage(String eyeType) {
  switch (eyeType) {
    case "봉황안(鳳眼)":
      return "관상학 최고의 눈으로, 성품이 인자하고 미래를 내다보는 지혜가 있습니다. 고귀한 기품과 함께 크게 성공할 상입니다";
    case "용안(龍眼)":
      return "극귀한 눈으로 제왕의 기상이 있습니다. 흑백이 분명하고 맑아 큰 뜻을 품고 성취하는 상입니다";
    case "사자안(獅眼)":
      return "크고 위엄 있는 눈으로 부귀할 상입니다. 호탕한 성격으로 주변을 이끌며 사업이나 정치에서 성공할 기상입니다";
    case "우안(牛眼)":
      return "둥글고 온화한 눈으로 느긋한 인품에 정이 많습니다. 인복이 있어 주변의 도움을 받으며 장수할 상입니다";
    case "청수안(淸秀眼)":
      return "맑고 또렷한 눈으로 지혜롭고 성실합니다. 주변의 신뢰를 얻어 안정적인 성공을 이루는 상입니다";
    case "세안(細眼)":
      return "사려 깊고 진중한 눈으로 주변인들이 믿고 의지합니다. 깊은 인간관계를 추구하며 전문 분야에서 성과를 낼 상입니다";
    case "정안(正眼)":
      return "균형 잡힌 눈으로 안정적인 성격입니다. 꾸준히 노력하여 성과를 이루며 대인관계가 원만한 상입니다";
    default:
      return "독특한 눈매로 개성이 돋보입니다";
  }
}

//---------------------- 관상학 기반 코 타입 분류 ----------------------//

/// 코 관상 해석
String _getNoseFortuneMessage(double noseScore, double centerScore) {
  if (noseScore > 0.8 && centerScore > 0.8) {
    return "콧대가 바르고 준두(콧망울)가 풍성하여 재물운이 좋습니다. 중년에 큰 활약을 펼쳐 재물을 축적할 상입니다";
  } else if (noseScore > 0.7) {
    return "코가 얼굴의 중앙에 바르게 자리하여 자아가 확실하고 주변과 조화를 이룹니다";
  } else if (noseScore > 0.6) {
    return "코의 형태가 자연스러워 성품이 원만하고 협조적입니다";
  } else if (noseScore > 0.5) {
    return "코가 특징적이어서 개성이 강합니다. 자신만의 방식으로 성공을 추구하는 타입입니다";
  } else {
    return "코의 특성상 경제적 기복이 있을 수 있으나, 근면함으로 극복할 수 있습니다";
  }
}

//---------------------- 관상학 기반 입술 타입 분류 ----------------------//

/// 입술 관상 해석
String _getLipsFortuneMessage(double lipsScore, double thicknessRatio) {
  if (lipsScore > 0.8) {
    return "입술이 도톰하고 입꼬리가 자연스러워 말에 힘이 있고 신뢰를 줍니다. 가정운이 좋고 평생 잘 먹고 잘 살 상입니다";
  } else if (lipsScore > 0.7 && thicknessRatio > 0.06) {
    return "두터운 입술로 정이 많고 감수성이 풍부합니다. 성실하고 봉사적이어서 주변의 신뢰를 받습니다";
  } else if (lipsScore > 0.6) {
    return "입술의 균형이 좋아 언행이 일치하고 신뢰감을 줍니다. 대인관계가 원만한 상입니다";
  } else if (thicknessRatio < 0.04) {
    return "입술이 얇아 화술에 뛰어나고 말을 잘합니다. 웅변력이 있어 남 앞에 나서는 일에 적합합니다";
  } else {
    return "입술이 개성적이어서 자신만의 매력이 있습니다";
  }
}

//---------------------- 관상학 기반 이마 분석 ----------------------//

/// 이마 관상 해석 (부모궁, 초년운)
String _getForeheadFortuneMessage(double foreheadScore, double foreheadRatio) {
  if (foreheadScore > 0.85 && foreheadRatio >= 0.32) {
    return "이마가 넓고 발달하여 머리가 좋고 재치가 넘칩니다. 부모덕이 있어 초년에 순탄하게 성공의 길을 갈 상입니다";
  } else if (foreheadScore > 0.7) {
    return "이마가 적절히 발달하여 지적이고 합리적입니다. 학습능력이 뛰어나 전문 분야에서 성과를 낼 상입니다";
  } else if (foreheadRatio < 0.28) {
    return "이마가 좁은 편이나 실용적이고 행동력이 있습니다. 자수성가형으로 노력으로 성공을 이루는 상입니다";
  } else {
    return "이마의 형태가 개성적이어서 창의적인 사고를 합니다";
  }
}

//---------------------- 종합 관상 분석 ----------------------//

/// 관상학 기반 종합 분석 메시지 생성 (다양한 요소 조합)
String _getFortuneAnalysis(
  Face face,
  int totalScore, {
  double eyesScore = 0.5,
  double noseScore = 0.5,
  double lipsScore = 0.5,
  double foreheadScore = 0.5,
  double symmetryScore = 0.5,
}) {
  List<String> analysis = [];

  final box = face.boundingBox;
  final faceRatio = box.height / box.width;

  // 눈 분석
  final leftEye = face.contours[FaceContourType.leftEye];
  final rightEye = face.contours[FaceContourType.rightEye];

  double eyeRatio = 0.35;
  double eyeWidth = 0;
  double eyeHeight = 0;
  if (leftEye != null && rightEye != null) {
    double avgHeight = (_getContourHeight(leftEye.points) + _getContourHeight(rightEye.points)) / 2;
    double avgWidth = (_getContourWidth(leftEye.points) + _getContourWidth(rightEye.points)) / 2;
    eyeRatio = avgWidth > 0 ? avgHeight / avgWidth : 0.35;
    eyeWidth = avgWidth;
    eyeHeight = avgHeight;
  }

  // 눈 관상 타입 결정
  String eyeType = _getEyeFortuneType(eyeRatio, symmetryScore);

  // 미소 확률
  final smileProb = face.smilingProbability ?? 0.0;

  // 입술 분석
  double lipsThickness = 0.05;
  double lipWidth = 0;
  final upperLip = face.contours[FaceContourType.upperLipTop];
  final lowerLip = face.contours[FaceContourType.lowerLipBottom];
  if (upperLip != null && lowerLip != null) {
    double upperH = _getContourHeight(upperLip.points);
    double lowerH = _getContourHeight(lowerLip.points);
    lipsThickness = (upperH + lowerH) / box.height;
    lipWidth = _getContourWidth([...upperLip.points, ...lowerLip.points]);
  }

  // 이마 비율
  double foreheadRatio = 0.32;
  final leftEyeLM = face.landmarks[FaceLandmarkType.leftEye];
  final rightEyeLM = face.landmarks[FaceLandmarkType.rightEye];
  if (leftEyeLM != null && rightEyeLM != null) {
    double eyeY = (leftEyeLM.position.y + rightEyeLM.position.y) / 2;
    foreheadRatio = (eyeY - box.top) / box.height;
  }

  // 코 위치 분석
  final nose = face.landmarks[FaceLandmarkType.noseBase];
  double nosePositionRatio = 0.6;
  if (nose != null) {
    nosePositionRatio = (nose.position.y - box.top) / box.height;
  }

  // 얼굴 각도 분석
  double headAngleY = face.headEulerAngleY ?? 0;
  double headAngleZ = face.headEulerAngleZ ?? 0;

  // === 고유 식별자 생성 (다양한 분석을 위해) ===
  // 각 요소의 특성을 조합하여 고유한 분석 패턴 생성
  int variationIndex = _getVariationIndex(
    eyeRatio: eyeRatio,
    eyesScore: eyesScore,
    noseScore: noseScore,
    lipsScore: lipsScore,
    foreheadScore: foreheadScore,
    symmetryScore: symmetryScore,
    lipsThickness: lipsThickness,
    foreheadRatio: foreheadRatio,
    headAngleY: headAngleY,
  );

  // === 점수별 + 변형별 종합 분석 ===
  if (totalScore >= 90) {
    analysis.add(_getHighScoreAnalysis(eyeType, variationIndex, symmetryScore, foreheadScore, foreheadRatio));
  } else if (totalScore >= 80) {
    analysis.add(_getMediumHighScoreAnalysis(eyeType, variationIndex, noseScore, symmetryScore, lipsScore, lipsThickness, smileProb));
  } else if (totalScore >= 70) {
    analysis.add(_getMediumScoreAnalysis(eyeType, variationIndex, eyesScore, noseScore, lipsScore, lipsThickness, foreheadScore, foreheadRatio));
  } else if (totalScore >= 60) {
    analysis.add(_getLowMediumScoreAnalysis(eyeType, variationIndex, eyesScore, noseScore, lipsScore, foreheadScore));
  } else if (totalScore >= 50) {
    analysis.add(_getLowScoreAnalysis(eyeType, variationIndex));
  } else {
    analysis.add("사진상으로 정확한 관상 분석이 어렵습니다");
    analysis.add("관상은 사진보다 실제 인상이 중요하니 직접 만나 확인하시길 권장합니다");
  }

  // 추가 특성 분석 (점수대별 다른 요소 강조)
  if (totalScore >= 60) {
    String additionalTrait = _getAdditionalTrait(
      variationIndex: variationIndex,
      totalScore: totalScore,
      eyesScore: eyesScore,
      noseScore: noseScore,
      lipsScore: lipsScore,
      foreheadScore: foreheadScore,
      symmetryScore: symmetryScore,
      lipsThickness: lipsThickness,
      foreheadRatio: foreheadRatio,
      smileProb: smileProb,
    );
    if (additionalTrait.isNotEmpty) {
      analysis.add(additionalTrait);
    }
  }

  // 직업 적성 분석
  if (totalScore >= 65) {
    String careerTrait = _getCareerSuitability(
      eyeType: eyeType,
      variationIndex: variationIndex,
      eyesScore: eyesScore,
      lipsScore: lipsScore,
      foreheadScore: foreheadScore,
      symmetryScore: symmetryScore,
    );
    if (careerTrait.isNotEmpty) {
      analysis.add(careerTrait);
    }
  }

  return analysis.where((s) => s.isNotEmpty).join(". ");
}

/// 변형 인덱스 계산 (다양한 분석을 위한 고유값)
int _getVariationIndex({
  required double eyeRatio,
  required double eyesScore,
  required double noseScore,
  required double lipsScore,
  required double foreheadScore,
  required double symmetryScore,
  required double lipsThickness,
  required double foreheadRatio,
  required double headAngleY,
}) {
  // 각 요소를 조합하여 0~99 사이의 인덱스 생성
  int index = 0;
  index += ((eyeRatio * 100).toInt() % 10) * 1;
  index += ((eyesScore * 100).toInt() % 10) * 10;
  index += ((noseScore * 100).toInt() % 5);
  index += ((lipsThickness * 1000).toInt() % 10);
  index += ((foreheadRatio * 100).toInt() % 10);
  index += ((headAngleY.abs() * 10).toInt() % 5);
  return index % 100;
}

/// 90점 이상: 귀상(貴相) 분석
String _getHighScoreAnalysis(String eyeType, int variationIndex, double symmetryScore, double foreheadScore, double foreheadRatio) {
  List<String> messages = [];

  // 눈 타입별 기본 메시지
  messages.add("【귀상(貴相)】 $eyeType을 지녔습니다");

  // 변형에 따른 추가 설명
  int subVariation = variationIndex % 6;
  switch (subVariation) {
    case 0:
      messages.add("${_getEyeFortuneMessage(eyeType)}");
      if (symmetryScore > 0.7) {
        messages.add("이목구비가 조화롭게 배치되어 귀인의 도움이 따르는 상입니다");
      }
      break;
    case 1:
      messages.add("눈에서 맑은 기운이 흘러 지혜와 통찰력이 뛰어납니다");
      messages.add("큰 뜻을 품고 이를 실현할 역량을 갖추었습니다");
      break;
    case 2:
      messages.add("${_getEyeFortuneMessage(eyeType)}");
      messages.add(_getForeheadFortuneMessage(foreheadScore, foreheadRatio));
      break;
    case 3:
      messages.add("눈빛이 총명하여 상황을 빠르게 파악하고 현명한 판단을 내립니다");
      messages.add("주변의 신뢰를 한몸에 받아 자연스럽게 리더의 자리에 오르는 상입니다");
      break;
    case 4:
      messages.add("${_getEyeFortuneMessage(eyeType)}");
      messages.add("복록(福祿)이 풍부하여 평생 의식주에 부족함이 없을 상입니다");
      break;
    case 5:
      messages.add("눈매가 수려하고 품격이 느껴져 주변에서 귀하게 대접받습니다");
      messages.add("대인관계에서 호감을 얻어 인복(人福)이 두터운 상입니다");
      break;
  }

  return messages.join(". ");
}

/// 80~89점: 길상(吉相) 분석
String _getMediumHighScoreAnalysis(String eyeType, int variationIndex, double noseScore, double symmetryScore, double lipsScore, double lipsThickness, double smileProb) {
  List<String> messages = [];

  int subVariation = variationIndex % 8;
  switch (subVariation) {
    case 0:
      messages.add("【길상(吉相)】 $eyeType을 지녔습니다");
      messages.add(_getEyeFortuneMessage(eyeType));
      messages.add(_getNoseFortuneMessage(noseScore, symmetryScore));
      break;
    case 1:
      messages.add("【길상(吉相)】 $eyeType으로 ${_getShortEyeMessage(eyeType)}");
      messages.add("코가 반듯하게 자리하여 중년 이후 재물운이 상승합니다");
      messages.add("성실한 노력이 결실을 맺어 안정적인 성공을 거두는 상입니다");
      break;
    case 2:
      messages.add("【길상(吉相)】 $eyeType을 지녀 통찰력이 뛰어납니다");
      messages.add(_getLipsFortuneMessage(lipsScore, lipsThickness));
      break;
    case 3:
      messages.add("【길상(吉相)】 $eyeType으로 맑은 기운이 감돕니다");
      messages.add("눈과 코, 입이 조화를 이루어 대인관계가 원만합니다");
      messages.add("주변의 도움으로 어려움을 쉽게 극복하는 상입니다");
      break;
    case 4:
      messages.add("【길상(吉相)】 $eyeType을 지녔습니다");
      messages.add("눈빛이 온화하면서도 힘이 있어 신뢰감을 줍니다");
      messages.add(_getNoseFortuneMessage(noseScore, symmetryScore));
      break;
    case 5:
      messages.add("【길상(吉相)】 $eyeType으로 ${_getShortEyeMessage(eyeType)}");
      messages.add("이목구비의 배치가 균형 잡혀 복록이 따르는 상입니다");
      if (smileProb > 0.2) {
        messages.add("밝은 기운이 감돌아 주변에 긍정적인 영향을 미칩니다");
      }
      break;
    case 6:
      messages.add("【길상(吉相)】 $eyeType을 지녀 지혜롭고 침착합니다");
      messages.add("어려운 상황에서도 냉정함을 유지하여 좋은 결과를 이끌어냅니다");
      break;
    case 7:
      messages.add("【길상(吉相)】 $eyeType으로 총명함이 느껴집니다");
      messages.add("학습능력이 뛰어나고 새로운 것을 빠르게 습득합니다");
      messages.add("전문 분야에서 두각을 나타낼 상입니다");
      break;
  }

  return messages.join(". ");
}

/// 70~79점 분석
String _getMediumScoreAnalysis(String eyeType, int variationIndex, double eyesScore, double noseScore, double lipsScore, double lipsThickness, double foreheadScore, double foreheadRatio) {
  List<String> messages = [];

  int subVariation = variationIndex % 8;
  switch (subVariation) {
    case 0:
      messages.add("$eyeType을 지녀 ${_getEyeFortuneMessage(eyeType)}");
      if (lipsScore > 0.6) {
        messages.add(_getLipsFortuneMessage(lipsScore, lipsThickness));
      }
      break;
    case 1:
      messages.add("$eyeType으로 ${_getShortEyeMessage(eyeType)}");
      messages.add("눈매가 또렷하여 주변의 호감을 얻습니다");
      messages.add(_getNoseFortuneMessage(noseScore, 0.6));
      break;
    case 2:
      messages.add("$eyeType을 지녔습니다");
      messages.add("성품이 원만하고 인정이 많아 주변에서 신뢰받습니다");
      messages.add("꾸준한 노력으로 점진적인 성공을 이루는 타입입니다");
      break;
    case 3:
      messages.add("$eyeType으로 차분하고 신중한 성격입니다");
      messages.add(_getForeheadFortuneMessage(foreheadScore, foreheadRatio));
      break;
    case 4:
      messages.add("$eyeType을 지녀 ${_getShortEyeMessage(eyeType)}");
      messages.add("대인관계가 원만하여 협업에 강점을 보입니다");
      if (noseScore > 0.6) {
        messages.add("재물운도 양호하여 안정적인 경제생활이 기대됩니다");
      }
      break;
    case 5:
      messages.add("$eyeType으로 온화하고 친근한 인상입니다");
      messages.add("주변 사람들과 조화를 이루며 팀워크가 뛰어납니다");
      break;
    case 6:
      messages.add("$eyeType을 지녔습니다. 눈빛에 진지함이 담겨 있습니다");
      messages.add("맡은 일에 책임감을 갖고 끝까지 완수하는 타입입니다");
      break;
    case 7:
      messages.add("$eyeType으로 ${_getShortEyeMessage(eyeType)}");
      messages.add(_getLipsFortuneMessage(lipsScore, lipsThickness));
      messages.add("언행이 일치하여 주변의 신뢰를 얻습니다");
      break;
  }

  return messages.join(". ");
}

/// 60~69점 분석
String _getLowMediumScoreAnalysis(String eyeType, int variationIndex, double eyesScore, double noseScore, double lipsScore, double foreheadScore) {
  List<String> messages = [];

  // 가장 강한 요소 찾기
  Map<String, double> scores = {
    '눈': eyesScore,
    '코': noseScore,
    '입': lipsScore,
    '이마': foreheadScore,
  };
  var bestFeature = scores.entries.reduce((a, b) => a.value > b.value ? a : b);

  int subVariation = variationIndex % 6;
  switch (subVariation) {
    case 0:
      messages.add("$eyeType으로 ${_getShortEyeMessage(eyeType)}");
      if (bestFeature.key == '눈' && bestFeature.value > 0.6) {
        messages.add("특히 눈이 맑고 또렷하여 신뢰감을 줍니다");
      }
      break;
    case 1:
      messages.add("$eyeType을 지녔습니다");
      messages.add("성실하고 꾸준한 노력으로 성과를 이루는 타입입니다");
      break;
    case 2:
      messages.add("$eyeType으로 차분한 성격이 느껴집니다");
      if (bestFeature.key == '코' && bestFeature.value > 0.6) {
        messages.add("코가 바르게 자리하여 성품이 곧고 정직합니다");
      }
      break;
    case 3:
      messages.add("$eyeType을 지녀 ${_getShortEyeMessage(eyeType)}");
      messages.add("안정적인 성격으로 팀 협업에 강점을 보입니다");
      break;
    case 4:
      messages.add("$eyeType으로 진지하고 성실한 인상입니다");
      if (bestFeature.key == '입' && bestFeature.value > 0.6) {
        messages.add("입술의 형태가 좋아 언변이 뛰어나고 소통을 잘합니다");
      }
      break;
    case 5:
      messages.add("$eyeType을 지녔습니다");
      messages.add("자신만의 페이스로 묵묵히 목표를 향해 나아가는 타입입니다");
      if (bestFeature.key == '이마' && bestFeature.value > 0.6) {
        messages.add("이마가 발달하여 지적 능력이 뛰어납니다");
      }
      break;
  }

  return messages.join(". ");
}

/// 50~59점 분석
String _getLowScoreAnalysis(String eyeType, int variationIndex) {
  List<String> messages = [];

  int subVariation = variationIndex % 4;
  switch (subVariation) {
    case 0:
      messages.add("$eyeType으로 ${_getShortEyeMessage(eyeType)}");
      messages.add("각 부위가 조화를 이루어 안정적인 운세를 지녔습니다");
      break;
    case 1:
      messages.add("$eyeType을 지녔습니다");
      messages.add("꾸준한 노력이 성공으로 이어질 상입니다");
      break;
    case 2:
      messages.add("$eyeType으로 차분하고 신중한 성격입니다");
      messages.add("급하게 서두르기보다 착실히 준비하여 성과를 내는 타입입니다");
      break;
    case 3:
      messages.add("$eyeType을 지녀 ${_getShortEyeMessage(eyeType)}");
      messages.add("자신만의 강점을 발휘할 분야를 찾으면 좋은 성과를 낼 수 있습니다");
      break;
  }

  return messages.join(". ");
}

/// 추가 특성 분석
String _getAdditionalTrait({
  required int variationIndex,
  required int totalScore,
  required double eyesScore,
  required double noseScore,
  required double lipsScore,
  required double foreheadScore,
  required double symmetryScore,
  required double lipsThickness,
  required double foreheadRatio,
  required double smileProb,
}) {
  int traitIndex = (variationIndex + totalScore) % 12;

  switch (traitIndex) {
    case 0:
      if (symmetryScore > 0.7) {
        return "이목구비의 조화가 뛰어나 첫인상에서 호감을 얻습니다";
      }
      break;
    case 1:
      if (eyesScore > 0.7) {
        return "눈빛에 힘이 있어 의지가 강하고 목표를 향해 나아가는 추진력이 있습니다";
      }
      break;
    case 2:
      if (noseScore > 0.7) {
        return "코가 반듯하여 자존심이 있고 원칙을 중시하는 성격입니다";
      }
      break;
    case 3:
      if (lipsScore > 0.7) {
        return "입술이 좋은 형태를 띠어 식복(食福)이 있고 말솜씨가 좋습니다";
      }
      break;
    case 4:
      if (foreheadScore > 0.7 && foreheadRatio > 0.3) {
        return "이마가 발달하여 학습능력이 뛰어나고 창의적인 사고를 합니다";
      }
      break;
    case 5:
      if (smileProb > 0.4) {
        return "밝은 표정에서 긍정적인 에너지가 느껴져 주변을 화기애애하게 만듭니다";
      }
      break;
    case 6:
      if (eyesScore > 0.6 && symmetryScore > 0.6) {
        return "눈과 이목구비가 조화를 이루어 품위 있는 인상을 줍니다";
      }
      break;
    case 7:
      if (noseScore > 0.6 && lipsScore > 0.6) {
        return "코와 입의 균형이 좋아 재물운과 식복이 함께 따릅니다";
      }
      break;
    case 8:
      if (lipsThickness > 0.05) {
        return "입술이 도톰하여 정이 많고 주변 사람을 잘 챙깁니다";
      } else {
        return "입술이 단정하여 말에 힘이 있고 설득력이 있습니다";
      }
    case 9:
      if (foreheadRatio > 0.33) {
        return "넓은 이마는 포용력을 상징하며 아랫사람을 잘 이끕니다";
      }
      break;
    case 10:
      if (symmetryScore > 0.65) {
        return "얼굴의 균형이 좋아 어떤 환경에서도 잘 적응하는 유연성이 있습니다";
      }
      break;
    case 11:
      if (eyesScore > 0.5 && noseScore > 0.5) {
        return "눈과 코가 조화를 이루어 지혜와 재물운을 함께 갖추었습니다";
      }
      break;
  }

  return "";
}

/// 직업 적성 분석
String _getCareerSuitability({
  required String eyeType,
  required int variationIndex,
  required double eyesScore,
  required double lipsScore,
  required double foreheadScore,
  required double symmetryScore,
}) {
  int careerIndex = variationIndex % 10;

  switch (careerIndex) {
    case 0:
      if (eyesScore > 0.7 && symmetryScore > 0.6) {
        return "대외적인 업무나 고객 응대에서 좋은 인상을 남길 수 있습니다";
      }
      break;
    case 1:
      if (foreheadScore > 0.7) {
        return "분석적인 업무나 기획 분야에서 역량을 발휘할 수 있습니다";
      }
      break;
    case 2:
      if (lipsScore > 0.7) {
        return "커뮤니케이션이 중요한 영업이나 상담 분야에 적합합니다";
      }
      break;
    case 3:
      if (symmetryScore > 0.7) {
        return "팀을 이끄는 리더십 역할에서 신뢰를 얻을 수 있습니다";
      }
      break;
    case 4:
      if (eyeType.contains("봉황") || eyeType.contains("용")) {
        return "전략적 의사결정이 필요한 경영 관련 분야에 적합합니다";
      }
      break;
    case 5:
      if (eyeType.contains("사자")) {
        return "추진력이 필요한 프로젝트 관리나 사업 분야에서 두각을 나타낼 수 있습니다";
      }
      break;
    case 6:
      if (eyeType.contains("우안")) {
        return "사람을 상대하는 서비스업이나 교육 분야에서 강점을 보일 수 있습니다";
      }
      break;
    case 7:
      if (eyeType.contains("세안")) {
        return "꼼꼼함이 필요한 전문직이나 연구 분야에 적합합니다";
      }
      break;
    case 8:
      if (foreheadScore > 0.6 && eyesScore > 0.6) {
        return "창의성과 분석력이 요구되는 기획이나 마케팅 분야에서 성과를 낼 수 있습니다";
      }
      break;
    case 9:
      if (lipsScore > 0.6 && symmetryScore > 0.6) {
        return "협상이나 조율이 필요한 업무에서 능력을 발휘할 수 있습니다";
      }
      break;
  }

  return "";
}

/// 간단한 눈 관상 메시지
String _getShortEyeMessage(String eyeType) {
  switch (eyeType) {
    case "봉황안(鳳眼)":
      return "지혜롭고 미래를 내다보는 안목이 있습니다";
    case "용안(龍眼)":
      return "큰 뜻을 품고 성취하는 기상이 있습니다";
    case "사자안(獅眼)":
      return "호탕하고 리더십이 있습니다";
    case "우안(牛眼)":
      return "온화하고 인복이 있습니다";
    case "청수안(淸秀眼)":
      return "맑고 성실하여 신뢰를 줍니다";
    case "세안(細眼)":
      return "사려 깊고 진중합니다";
    case "정안(正眼)":
      return "균형 잡히고 안정적입니다";
    default:
      return "개성이 돋보입니다";
  }
}

//---------------------- 기업 적합도 메시지 (관상학 + 실용적 해석) ----------------------//

/// 기업 관점 메시지 (2~3점 단위 세분화, 관상학 용어 적용)
String getWorkplaceCompatibilityMessage(int score) {
  // === 98~100점 ===
  if (score >= 98) {
    return "⭐⭐ 극귀상(極貴相)! 용안 또는 봉황안에 가까운 빼어난 인상으로, 조직의 대표성을 갖춘 리더 자질입니다.";
  }
  // === 95~97점 ===
  else if (score >= 95) {
    return "⭐⭐ 귀상(貴相)! 이목구비가 조화롭고 기품이 있어 VIP 대응이나 경영진급 역할에 최적입니다.";
  }
  // === 92~94점 ===
  else if (score >= 92) {
    return "⭐ 대길상(大吉相)! 눈이 맑고 인상이 빼어나 고위직이나 대외 업무에 적합합니다.";
  }
  // === 90~91점 ===
  else if (score >= 90) {
    return "⭐ 길상(吉相)! 복록이 풍부한 인상으로 고객 미팅, 프레젠테이션에 적합합니다.";
  }
  // === 88~89점 ===
  else if (score >= 88) {
    return "★★ 상길(上吉)! 신뢰감 있는 인상으로 핵심 프로젝트 리더에 추천됩니다.";
  }
  // === 85~87점 ===
  else if (score >= 85) {
    return "★★ 길(吉)! 안정감 있고 전문적인 인상으로 중요 업무를 맡기기 좋습니다.";
  }
  // === 83~84점 ===
  else if (score >= 83) {
    return "★ 소길(小吉)! 믿음직한 인상으로 팀 리더로 성장할 잠재력이 있습니다.";
  }
  // === 80~82점 ===
  else if (score >= 80) {
    return "★ 평길(平吉)! 성실하고 꼼꼼한 인상으로 장기 근속이 기대됩니다.";
  }
  // === 78~79점 ===
  else if (score >= 78) {
    return "◆◆ 호상(好相)! 호감 가는 인상으로 팀 핵심 인력이 될 가능성이 높습니다.";
  }
  // === 75~77점 ===
  else if (score >= 75) {
    return "◆◆ 양상(良相)! 친근하고 협조적인 인상으로 팀워크가 기대됩니다.";
  }
  // === 73~74점 ===
  else if (score >= 73) {
    return "◆ 평상(平相)! 무난하고 조화로운 인상으로 팀 협업에 적합합니다.";
  }
  // === 70~72점 ===
  else if (score >= 70) {
    return "◆ 온상(穩相)! 안정적이고 차분한 인상으로 꾸준한 성과가 기대됩니다.";
  }
  // === 68~69점 ===
  else if (score >= 68) {
    return "○○ 정상(正相)! 진지한 인상으로 맡은 일에 집중하는 타입입니다.";
  }
  // === 65~67점 ===
  else if (score >= 65) {
    return "○○ 중상(中相)! 차분한 인상으로 꾸준한 업무 수행이 기대됩니다.";
  }
  // === 63~64점 ===
  else if (score >= 63) {
    return "○ 심상(深相)! 신중한 인상으로 분석적인 업무에 적합해 보입니다.";
  }
  // === 60~62점 ===
  else if (score >= 60) {
    return "○ 근상(勤相)! 근면한 인상으로 전문 분야에서 역량을 확인해 보세요.";
  }
  // === 58~59점 ===
  else if (score >= 58) {
    return "△△ 면접 권장! 개성 있는 인상으로 직접 대화를 통해 판단하시길 권장합니다.";
  }
  // === 55~57점 ===
  else if (score >= 55) {
    return "△△ 추가 확인! 조용한 인상으로 면접에서 커뮤니케이션 능력을 확인하세요.";
  }
  // === 53~54점 ===
  else if (score >= 53) {
    return "△ 면접 필요! 차분한 인상으로 면접에서 실제 역량을 확인해 보세요.";
  }
  // === 50~52점 ===
  else if (score >= 50) {
    return "△ 직접 확인! 사진상 인상과 실제가 다를 수 있으니 면접을 권장합니다.";
  }
  // === 48~49점 ===
  else if (score >= 48) {
    return "▽▽ 면접 필수! 사진으로 판단이 어려우니 직접 만나보시길 권장합니다.";
  }
  // === 45~47점 ===
  else if (score >= 45) {
    return "▽▽ 신중 검토! 면접을 통해 실제 역량과 태도를 확인해 보세요.";
  }
  // === 43~44점 ===
  else if (score >= 43) {
    return "▽ 추가 검토! 사진 조건에 따라 달라 보일 수 있으니 면접이 필요합니다.";
  }
  // === 40~42점 ===
  else if (score >= 40) {
    return "▽ 면접 권장! 사진 품질 문제일 수 있으니 직접 확인이 필요합니다.";
  }
  // === 38~39점 ===
  else if (score >= 38) {
    return "◇◇ 직접 확인! 조명이나 각도 문제일 수 있으니 면접을 권장합니다.";
  }
  // === 35~37점 ===
  else if (score >= 35) {
    return "◇◇ 사진 재검토! 사진 조건에 따른 영향이 클 수 있습니다.";
  }
  // === 33~34점 ===
  else if (score >= 33) {
    return "◇ 분석 제한! 사진 품질로 인해 정확한 분석이 어렵습니다.";
  }
  // === 30~32점 ===
  else if (score >= 30) {
    return "◇ 사진 권장! 더 좋은 품질의 사진으로 재분석을 권장합니다.";
  }
  // === 28~29점 ===
  else if (score >= 28) {
    return "※ 분석 어려움! 얼굴 인식이 불안정합니다. 정면 사진을 권장합니다.";
  }
  // === 25~27점 ===
  else if (score >= 25) {
    return "※ 재촬영 권장! 조명과 각도를 조정한 새 사진이 필요합니다.";
  }
  // === 23~24점 ===
  else if (score >= 23) {
    return "※ 사진 문제! 얼굴이 명확하지 않습니다. 밝은 조명의 정면 사진을 권장합니다.";
  }
  // === 20~22점 ===
  else if (score >= 20) {
    return "※ 인식 실패! 얼굴 인식이 어렵습니다. 선명한 정면 사진으로 다시 시도하세요.";
  }
  // === 20점 미만 ===
  else {
    return "※ 분석 불가! 얼굴을 인식할 수 없습니다. 선명한 정면 사진을 업로드해 주세요.";
  }
}

/// 기존 호환성 함수
String getPersonalityMessageByTotal(int score) {
  return getWorkplaceCompatibilityMessage(score);
}

/// 기존 호환성 함수
String getDetailedFaceAnalysis(
  Face face,
  int totalScore, {
  double eyesScore = 0.5,
  double noseScore = 0.5,
  double lipsScore = 0.5,
  double symmetryScore = 0.5,
}) {
  return _getFortuneAnalysis(
    face,
    totalScore,
    eyesScore: eyesScore,
    noseScore: noseScore,
    lipsScore: lipsScore,
    symmetryScore: symmetryScore,
  );
}
