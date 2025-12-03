import 'dart:io';
import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// (A) 관상 점수 계산 함수 (단일 Face) - 기업 적합도 관점
Map<String, dynamic> calculateFortuneScore(Face face) {
  // 7개 항목 분석: 얼굴형, 눈, 코, 입술, 이마비율, 대칭성, 인상
  double faceShapeScore = _calcFaceShapeScore(face);
  double eyesScore = _calcEyesScore(face);
  double noseScore = _calcNoseScore(face);
  double lipsScore = _calcLipsScore(face);
  double foreheadScore = _calcForeheadScore(face);
  double symmetryScore = _calcSymmetryScore(face);
  double impressionScore = _calcImpressionScore(face);

  // 가중치 적용 (총 100점)
  // 눈(25%) + 얼굴형(20%) + 입술(15%) + 코(15%) + 대칭성(10%) + 이마(10%) + 인상(5%)
  double totalScore = (eyesScore * 0.25) +
      (faceShapeScore * 0.20) +
      (lipsScore * 0.15) +
      (noseScore * 0.15) +
      (symmetryScore * 0.10) +
      (foreheadScore * 0.10) +
      (impressionScore * 0.05);

  // 0~100 범위로 정규화
  totalScore = (totalScore * 100).clamp(0.0, 100.0);

  final int finalScore = totalScore.round();
  final comment = getWorkplaceCompatibilityMessage(finalScore);
  final detailAnalysis = getDetailedFaceAnalysis(face, finalScore);

  return {
    'faceShapeScore': (faceShapeScore * 20).round(),
    'eyesScore': (eyesScore * 25).round(),
    'noseScore': (noseScore * 15).round(),
    'lipsScore': (lipsScore * 15).round(),
    'foreheadScore': (foreheadScore * 10).round(),
    'symmetryScore': (symmetryScore * 10).round(),
    'impressionScore': (impressionScore * 5).round(),
    'totalScore': finalScore,
    'comment': comment,
    'detailAnalysis': detailAnalysis,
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
      return null; // 얼굴 없음
    }
    // 첫 번째 얼굴만 점수 계산
    final face = faces.first;
    final result = calculateFortuneScore(face);
    return result['totalScore'] as int;
  } catch (e) {
    // 에러 발생 시 null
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

      // 최고 점수 갱신
      if (bestFace == null || score > (bestScore ?? -1)) {
        bestFace = face;
        bestScore = score;
      }
    }
  }

  if (scores.isEmpty) {
    return null; // 얼굴 인식 실패 (단 한 번도)
  }

  // 평균 점수
  final sum = scores.reduce((a, b) => a + b);
  final avg = sum / scores.length;
  final avgScore = avg.round();

  // 평균 점수 기반 코멘트
  final avgComment = getWorkplaceCompatibilityMessage(avgScore);

  // 최고 점수 얼굴에 대한 코멘트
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

//---------------------- 개선된 내부 계산 로직들 ----------------------//

/// 얼굴형 점수 (0.0 ~ 1.0) - 황금비율 1:1.618 기준
double _calcFaceShapeScore(Face face) {
  final box = face.boundingBox;
  final width = box.width;
  final height = box.height;

  // 이상적인 얼굴 비율: 1:1.3 ~ 1:1.5 (동양인 기준)
  final ratio = height / width;
  final idealRatio = 1.4;
  final diff = (ratio - idealRatio).abs();

  // 차이가 0이면 1.0, 0.5 이상이면 0
  double score = 1.0 - (diff / 0.5);
  return score.clamp(0.0, 1.0);
}

/// 눈 점수 (0.0 ~ 1.0) - 크기, 대칭성, 위치
double _calcEyesScore(Face face) {
  final leftContour = face.contours[FaceContourType.leftEye];
  final rightContour = face.contours[FaceContourType.rightEye];

  if (leftContour == null || rightContour == null) return 0.5;

  final leftPoints = leftContour.points;
  final rightPoints = rightContour.points;

  if (leftPoints.isEmpty || rightPoints.isEmpty) return 0.5;

  // 눈 크기 계산
  double leftWidth = _getContourWidth(leftPoints);
  double rightWidth = _getContourWidth(rightPoints);
  double leftHeight = _getContourHeight(leftPoints);
  double rightHeight = _getContourHeight(rightPoints);

  // 눈 크기 대칭성 (0~1)
  double widthSymmetry = 1.0 - ((leftWidth - rightWidth).abs() / max(leftWidth, rightWidth)).clamp(0.0, 1.0);
  double heightSymmetry = 1.0 - ((leftHeight - rightHeight).abs() / max(leftHeight, rightHeight)).clamp(0.0, 1.0);

  // 눈 비율 (세로/가로) - 이상적 0.3~0.5
  double leftRatio = leftHeight / leftWidth;
  double rightRatio = rightHeight / rightWidth;
  double avgRatio = (leftRatio + rightRatio) / 2;
  double ratioScore = 1.0 - ((avgRatio - 0.4).abs() / 0.3).clamp(0.0, 1.0);

  // 종합 점수
  double score = (widthSymmetry * 0.3) + (heightSymmetry * 0.3) + (ratioScore * 0.4);
  return score.clamp(0.0, 1.0);
}

/// 코 점수 (0.0 ~ 1.0) - 중앙 위치, 비율
double _calcNoseScore(Face face) {
  final nose = face.landmarks[FaceLandmarkType.noseBase];
  if (nose == null) return 0.5;

  final box = face.boundingBox;
  final centerX = box.left + box.width / 2;

  // 코가 얼굴 중앙에 있는지 (대칭성)
  final dx = (nose.position.x - centerX).abs();
  final maxDeviation = box.width * 0.1; // 10% 이내면 만점
  double centerScore = 1.0 - (dx / maxDeviation).clamp(0.0, 1.0);

  // 코 위치가 얼굴의 적절한 위치에 있는지 (세로 기준)
  final noseY = nose.position.y - box.top;
  final faceHeight = box.height;
  final idealNosePosition = faceHeight * 0.6; // 얼굴 높이의 60% 위치
  final positionDiff = (noseY - idealNosePosition).abs();
  double positionScore = 1.0 - (positionDiff / (faceHeight * 0.2)).clamp(0.0, 1.0);

  double score = (centerScore * 0.6) + (positionScore * 0.4);
  return score.clamp(0.0, 1.0);
}

/// 입술 점수 (0.0 ~ 1.0) - 크기, 비율, 위치
double _calcLipsScore(Face face) {
  final upperLip = face.contours[FaceContourType.upperLipTop];
  final lowerLip = face.contours[FaceContourType.lowerLipBottom];

  if (upperLip == null || lowerLip == null) return 0.5;

  final upperPoints = upperLip.points;
  final lowerPoints = lowerLip.points;

  if (upperPoints.isEmpty || lowerPoints.isEmpty) return 0.5;

  // 입술 너비
  double lipWidth = _getContourWidth([...upperPoints, ...lowerPoints]);

  // 얼굴 너비 대비 입술 너비 비율 (이상적: 0.4~0.5)
  final box = face.boundingBox;
  double widthRatio = lipWidth / box.width;
  double ratioScore = 1.0 - ((widthRatio - 0.45).abs() / 0.15).clamp(0.0, 1.0);

  // 입술 두께 (상하 입술 포인트 개수로 추정)
  double thickness = (upperPoints.length + lowerPoints.length) / 2;
  double thicknessScore = (thickness / 20).clamp(0.0, 1.0);

  double score = (ratioScore * 0.6) + (thicknessScore * 0.4);
  return score.clamp(0.0, 1.0);
}

/// 이마 비율 점수 (0.0 ~ 1.0)
double _calcForeheadScore(Face face) {
  final box = face.boundingBox;

  // 눈 위치로 이마 추정
  final leftEye = face.landmarks[FaceLandmarkType.leftEye];
  final rightEye = face.landmarks[FaceLandmarkType.rightEye];

  if (leftEye == null || rightEye == null) return 0.5;

  double eyeY = (leftEye.position.y + rightEye.position.y) / 2;
  double foreheadHeight = eyeY - box.top;
  double foreheadRatio = foreheadHeight / box.height;

  // 이상적인 이마 비율: 0.28~0.35 (얼굴 높이의 약 1/3)
  double idealRatio = 0.32;
  double diff = (foreheadRatio - idealRatio).abs();
  double score = 1.0 - (diff / 0.15).clamp(0.0, 1.0);

  return score.clamp(0.0, 1.0);
}

/// 전체 대칭성 점수 (0.0 ~ 1.0)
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
  double eyeSymmetry = 1.0 - ((leftEyeDist - rightEyeDist).abs() / box.width * 2).clamp(0.0, 1.0);

  // 볼 대칭 (있는 경우)
  double cheekSymmetry = 0.5;
  if (leftCheek != null && rightCheek != null) {
    double leftCheekDist = (leftCheek.position.x - centerX).abs();
    double rightCheekDist = (rightCheek.position.x - centerX).abs();
    cheekSymmetry = 1.0 - ((leftCheekDist - rightCheekDist).abs() / box.width * 2).clamp(0.0, 1.0);
  }

  double score = (eyeSymmetry * 0.6) + (cheekSymmetry * 0.4);
  return score.clamp(0.0, 1.0);
}

/// 전체 인상 점수 (0.0 ~ 1.0) - 얼굴 각도, 표정
double _calcImpressionScore(Face face) {
  double score = 0.5;

  // 얼굴 각도 (정면일수록 높은 점수)
  if (face.headEulerAngleY != null) {
    double yAngle = face.headEulerAngleY!.abs();
    score += (1.0 - (yAngle / 30).clamp(0.0, 1.0)) * 0.3;
  }

  if (face.headEulerAngleZ != null) {
    double zAngle = face.headEulerAngleZ!.abs();
    score += (1.0 - (zAngle / 20).clamp(0.0, 1.0)) * 0.2;
  }

  // 미소 감지 (웃는 얼굴일수록 긍정적)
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

//---------------------- 상세 분석 결과 ----------------------//

/// 얼굴 상세 분석 결과
String getDetailedFaceAnalysis(Face face, int totalScore) {
  List<String> traits = [];

  // 얼굴형 분석
  final box = face.boundingBox;
  final ratio = box.height / box.width;
  if (ratio > 1.5) {
    traits.add("긴 얼굴형으로 차분하고 신중한 인상");
  } else if (ratio < 1.2) {
    traits.add("둥근 얼굴형으로 친근하고 포용력 있는 인상");
  } else {
    traits.add("균형 잡힌 얼굴형으로 안정감 있는 인상");
  }

  // 눈 분석
  final leftEye = face.contours[FaceContourType.leftEye];
  final rightEye = face.contours[FaceContourType.rightEye];
  if (leftEye != null && rightEye != null) {
    double avgHeight = (_getContourHeight(leftEye.points) + _getContourHeight(rightEye.points)) / 2;
    double avgWidth = (_getContourWidth(leftEye.points) + _getContourWidth(rightEye.points)) / 2;
    if (avgHeight / avgWidth > 0.4) {
      traits.add("눈이 크고 또렷하여 표현력이 풍부함");
    } else {
      traits.add("눈이 가늘어 섬세하고 분석적인 성향");
    }
  }

  // 미소 분석
  if (face.smilingProbability != null && face.smilingProbability! > 0.5) {
    traits.add("밝은 미소로 긍정적인 에너지 전달");
  }

  return traits.join(", ");
}

//---------------------- 기업 적합도 메시지 (10점 단위) ----------------------//

/// 기업과의 업무 적합도/궁합 메시지
String getWorkplaceCompatibilityMessage(int score) {
  // 10점 단위로 구분하여 더 정교한 분석 제공
  if (score >= 95) {
    return "⭐ 최상위 적합도! 타고난 리더십과 신뢰감 있는 인상으로 어떤 조직에서든 핵심 인재로 인정받을 상입니다. 자신감 넘치는 표정과 균형 잡힌 이목구비가 상대방에게 강한 신뢰를 줍니다. 중요한 프로젝트나 대외 업무에서 특히 빛을 발할 것입니다.";
  } else if (score >= 90) {
    return "⭐ 탁월한 적합도! 균형 잡힌 인상과 또렷한 이목구비로 첫인상에서 호감을 얻기 쉽습니다. 상대방에게 전문성과 신뢰감을 동시에 전달하는 얼굴상으로, 고객 응대나 비즈니스 미팅에서 강점을 발휘합니다.";
  } else if (score >= 85) {
    return "★ 우수한 적합도! 안정감 있는 인상으로 팀 내에서 믿음직한 동료로 인식됩니다. 차분하면서도 단정한 이미지가 업무 환경에서 긍정적으로 작용하며, 꾸준한 성과를 낼 수 있는 관상입니다.";
  } else if (score >= 80) {
    return "★ 높은 적합도! 친근하면서도 진지한 인상의 조화가 돋보입니다. 협업 시 원활한 소통이 가능하고, 팀워크가 중요한 업무에서 좋은 성과를 낼 것입니다. 상대방이 편안함을 느끼는 얼굴상입니다.";
  } else if (score >= 75) {
    return "◆ 좋은 적합도! 성실하고 꼼꼼한 인상으로 세부 업무나 분석 업무에 적합합니다. 조용히 집중하는 모습이 신뢰를 주며, 꾸준한 노력으로 인정받는 타입입니다. 미소를 더하면 호감도가 상승합니다.";
  } else if (score >= 70) {
    return "◆ 양호한 적합도! 차분하고 사려 깊은 인상입니다. 급하지 않고 신중하게 판단하는 스타일로 보이며, 연구직이나 기획 업무에서 강점을 보일 수 있습니다. 적극적인 표현이 더해지면 더욱 좋습니다.";
  } else if (score >= 65) {
    return "○ 무난한 적합도! 개성 있는 인상으로 창의적인 업무에서 강점을 발휘할 수 있습니다. 독립적인 업무 스타일이 어울리며, 자신만의 영역에서 전문성을 쌓으면 크게 성장할 관상입니다.";
  } else if (score >= 60) {
    return "○ 보통 적합도! 편안하고 소탈한 인상입니다. 대인관계에서 부담 없이 다가갈 수 있는 분위기로, 팀 내 중재자 역할에 적합합니다. 자신감 있는 표정 연습이 업무 능력 어필에 도움이 됩니다.";
  } else if (score >= 55) {
    return "△ 발전 가능성 높음! 섬세하고 감수성이 풍부한 인상입니다. 예술적 감각이나 고객 공감 능력이 요구되는 업무에서 강점을 보일 수 있습니다. 밝은 표정 관리로 첫인상을 개선하면 좋겠습니다.";
  } else if (score >= 50) {
    return "△ 잠재력 있음! 진지하고 깊이 있는 인상입니다. 겉으로는 과묵해 보이지만 내면의 열정이 큰 타입으로, 전문 분야에서 깊이 있는 성과를 낼 수 있습니다. 소통 능력을 키우면 시너지가 날 것입니다.";
  } else if (score >= 45) {
    return "▽ 개선 여지 있음! 독특한 개성이 돋보이는 인상입니다. 창의적이고 자유로운 업무 환경에서 역량을 발휘할 수 있으며, 본인만의 스타일로 차별화된 성과를 낼 가능성이 있습니다.";
  } else if (score >= 40) {
    return "▽ 노력 필요! 다소 경직된 인상으로 보일 수 있습니다. 의식적으로 부드러운 표정을 짓고, 상대방과 눈 맞춤을 늘리면 업무 환경에서의 인상이 크게 개선될 것입니다.";
  } else if (score >= 35) {
    return "◇ 관리 필요! 피곤하거나 무표정해 보일 수 있는 인상입니다. 충분한 휴식과 함께 긍정적인 표정 연습이 필요합니다. 밝은 에너지를 보여주면 주변의 인식이 달라질 것입니다.";
  } else if (score >= 30) {
    return "◇ 개선 권장! 첫인상에서 다소 차갑게 느껴질 수 있습니다. 미소와 친근한 제스처를 의식적으로 사용하면 대인관계와 업무 협업에서 긍정적인 변화가 있을 것입니다.";
  } else {
    return "※ 분석 어려움! 얼굴 인식이 불완전하거나 사진 품질 문제일 수 있습니다. 정면을 바라보는 밝은 사진으로 다시 분석해보시길 권장합니다.";
  }
}

/// 기존 호환성을 위한 함수 (deprecated, 새 함수 사용 권장)
String getPersonalityMessageByTotal(int score) {
  return getWorkplaceCompatibilityMessage(score);
}
