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

//---------------------- 상세 분석 결과 (기업 관점) ----------------------//

/// 얼굴 상세 분석 결과 - 기업이 유저를 평가하는 관점
String getDetailedFaceAnalysis(Face face, int totalScore) {
  List<String> traits = [];

  // 얼굴형 분석 (세분화)
  final box = face.boundingBox;
  final ratio = box.height / box.width;
  traits.add(_getFaceShapeAnalysis(ratio, totalScore));

  // 눈 분석 (세분화)
  final leftEye = face.contours[FaceContourType.leftEye];
  final rightEye = face.contours[FaceContourType.rightEye];
  if (leftEye != null && rightEye != null) {
    double avgHeight = (_getContourHeight(leftEye.points) + _getContourHeight(rightEye.points)) / 2;
    double avgWidth = (_getContourWidth(leftEye.points) + _getContourWidth(rightEye.points)) / 2;
    double eyeRatio = avgWidth > 0 ? avgHeight / avgWidth : 0;
    traits.add(_getEyeAnalysis(eyeRatio, totalScore));
  }

  // 대칭성 기반 분석
  final symmetryTrait = _getSymmetryAnalysis(face, totalScore);
  if (symmetryTrait.isNotEmpty) {
    traits.add(symmetryTrait);
  }

  // 미소/표정 분석 (세분화)
  if (face.smilingProbability != null) {
    traits.add(_getExpressionAnalysis(face.smilingProbability!, totalScore));
  }

  // 점수대별 추가 특성
  traits.add(_getScoreBasedTrait(totalScore));

  return traits.where((t) => t.isNotEmpty).join(". ");
}

/// 얼굴형 분석 - 기업 관점 (10단계 세분화)
String _getFaceShapeAnalysis(double ratio, int totalScore) {
  if (ratio > 1.6) {
    if (totalScore >= 80) return "긴 얼굴형으로 지적이고 세련된 이미지를 가진 지원자입니다";
    if (totalScore >= 60) return "긴 얼굴형으로 차분하고 신중한 업무 스타일이 예상됩니다";
    return "긴 얼굴형으로 집중력이 높은 업무에 적합해 보입니다";
  } else if (ratio > 1.45) {
    if (totalScore >= 80) return "갸름한 얼굴형으로 단정하고 전문적인 인상의 지원자입니다";
    if (totalScore >= 60) return "갸름한 얼굴형으로 깔끔하고 정돈된 이미지가 돋보입니다";
    return "갸름한 얼굴형으로 꼼꼼한 업무 처리가 기대됩니다";
  } else if (ratio > 1.35) {
    if (totalScore >= 80) return "이상적인 얼굴 비율로 균형감과 안정감을 갖춘 지원자입니다";
    if (totalScore >= 60) return "균형 잡힌 얼굴형으로 조화로운 대인관계가 예상됩니다";
    return "균형 잡힌 얼굴형으로 다양한 업무 환경에 적응력이 좋아 보입니다";
  } else if (ratio > 1.25) {
    if (totalScore >= 80) return "부드러운 얼굴형으로 친화력이 뛰어난 지원자입니다";
    if (totalScore >= 60) return "온화한 얼굴형으로 팀 협업에 강점이 있어 보입니다";
    return "편안한 인상의 얼굴형으로 고객 응대 업무에 적합해 보입니다";
  } else if (ratio > 1.15) {
    if (totalScore >= 80) return "둥근 얼굴형으로 친근하고 신뢰감을 주는 지원자입니다";
    if (totalScore >= 60) return "둥근 얼굴형으로 포용력 있는 리더십이 기대됩니다";
    return "둥근 얼굴형으로 원만한 대인관계가 예상됩니다";
  } else {
    if (totalScore >= 80) return "넓은 얼굴형으로 듬직하고 책임감 있는 인상의 지원자입니다";
    if (totalScore >= 60) return "넓은 얼굴형으로 안정적이고 믿음직한 이미지입니다";
    return "넓은 얼굴형으로 꾸준한 업무 수행이 기대됩니다";
  }
}

/// 눈 분석 - 기업 관점 (8단계 세분화)
String _getEyeAnalysis(double eyeRatio, int totalScore) {
  if (eyeRatio > 0.5) {
    if (totalScore >= 80) return "크고 또렷한 눈으로 적극적이고 열정적인 업무 태도가 예상됩니다";
    if (totalScore >= 60) return "눈이 크고 또렷하여 의사소통 능력이 뛰어나 보입니다";
    return "큰 눈으로 표현력이 풍부하고 창의적인 업무에 적합해 보입니다";
  } else if (eyeRatio > 0.4) {
    if (totalScore >= 80) return "선명한 눈매로 명확한 판단력과 결단력이 느껴집니다";
    if (totalScore >= 60) return "또렷한 눈매로 집중력 있는 업무 처리가 기대됩니다";
    return "밝은 눈매로 긍정적인 업무 태도가 예상됩니다";
  } else if (eyeRatio > 0.32) {
    if (totalScore >= 80) return "균형 잡힌 눈매로 분석적이면서도 친근한 인상입니다";
    if (totalScore >= 60) return "안정적인 눈매로 꼼꼼한 업무 스타일이 예상됩니다";
    return "차분한 눈매로 신중한 의사결정이 기대됩니다";
  } else {
    if (totalScore >= 80) return "날카로운 눈매로 세밀하고 정확한 업무 처리가 기대됩니다";
    if (totalScore >= 60) return "가는 눈매로 섬세하고 분석적인 성향이 예상됩니다";
    return "예리한 눈매로 디테일한 업무에 강점이 있어 보입니다";
  }
}

/// 대칭성 분석 - 기업 관점
String _getSymmetryAnalysis(Face face, int totalScore) {
  final leftEye = face.landmarks[FaceLandmarkType.leftEye];
  final rightEye = face.landmarks[FaceLandmarkType.rightEye];

  if (leftEye == null || rightEye == null) return "";

  final box = face.boundingBox;
  final centerX = box.left + box.width / 2;
  double leftDist = (leftEye.position.x - centerX).abs();
  double rightDist = (rightEye.position.x - centerX).abs();
  double symmetryRatio = leftDist > 0 ? rightDist / leftDist : 1.0;

  if (symmetryRatio > 0.95 && symmetryRatio < 1.05) {
    if (totalScore >= 80) return "대칭적인 이목구비로 신뢰감과 전문성이 돋보입니다";
    if (totalScore >= 60) return "균형 잡힌 이목구비로 안정적인 인상을 줍니다";
    return "조화로운 이목구비로 호감가는 첫인상입니다";
  } else if (symmetryRatio > 0.85 && symmetryRatio < 1.15) {
    return "자연스러운 이목구비로 편안한 인상을 줍니다";
  }
  return "개성 있는 이목구비로 기억에 남는 인상입니다";
}

/// 표정 분석 - 기업 관점 (6단계 세분화)
String _getExpressionAnalysis(double smilingProbability, int totalScore) {
  if (smilingProbability > 0.8) {
    if (totalScore >= 80) return "밝고 자신감 있는 미소로 긍정적인 팀 분위기 조성이 기대됩니다";
    if (totalScore >= 60) return "환한 미소로 고객 응대나 영업 업무에 강점이 있어 보입니다";
    return "밝은 표정으로 원활한 커뮤니케이션이 기대됩니다";
  } else if (smilingProbability > 0.5) {
    if (totalScore >= 80) return "부드러운 미소로 친근하면서도 전문적인 이미지입니다";
    if (totalScore >= 60) return "온화한 표정으로 팀 내 조화를 이끌 것으로 보입니다";
    return "편안한 표정으로 대인관계가 원만할 것으로 예상됩니다";
  } else if (smilingProbability > 0.2) {
    if (totalScore >= 80) return "차분한 표정으로 신중하고 전문적인 업무 태도가 예상됩니다";
    if (totalScore >= 60) return "진지한 표정으로 책임감 있는 업무 수행이 기대됩니다";
    return "침착한 표정으로 집중력이 필요한 업무에 적합해 보입니다";
  } else {
    if (totalScore >= 70) return "절제된 표정으로 냉철한 판단력이 예상됩니다";
    return "진중한 표정으로 분석적인 업무에 강점이 있어 보입니다";
  }
}

/// 점수대별 추가 특성 - 기업 관점 (1점 단위 세분화)
String _getScoreBasedTrait(int totalScore) {
  // 100점 ~ 96점
  if (totalScore == 100) {
    return "종합적으로 완벽한 인상으로, 최고 수준의 대외 업무와 임원급 역할에 최적입니다";
  } else if (totalScore == 99) {
    return "탁월한 인상으로, CEO 미팅이나 VIP 고객 응대에 완벽히 어울리는 인재입니다";
  } else if (totalScore == 98) {
    return "뛰어난 인상으로, 핵심 프로젝트 리더나 대표 발표자로 적합합니다";
  } else if (totalScore == 97) {
    return "최상위 인상으로, 중요한 비즈니스 협상이나 파트너십 구축에 적합합니다";
  } else if (totalScore == 96) {
    return "리더십이 느껴지는 인상으로, 팀장급 이상의 핵심 포지션에 적합합니다";
  }
  // 95점 ~ 91점
  else if (totalScore == 95) {
    return "종합적으로 뛰어난 인상으로, 대외 업무나 리더 역할에 최적의 지원자입니다";
  } else if (totalScore == 94) {
    return "자신감 넘치는 인상으로, 고객 프레젠테이션에 탁월한 역량을 보일 것입니다";
  } else if (totalScore == 93) {
    return "전문적인 인상으로, 중요한 고객 미팅을 성공적으로 이끌 수 있습니다";
  } else if (totalScore == 92) {
    return "신뢰감 있는 인상으로, 핵심 프로젝트에 투입하기에 적합합니다";
  } else if (totalScore == 91) {
    return "안정적이면서 역동적인 인상으로, 다양한 업무에서 성과를 낼 것입니다";
  }
  // 90점 ~ 86점
  else if (totalScore == 90) {
    return "매우 좋은 인상으로, 중요한 고객 미팅이나 프레젠테이션에 적합한 지원자입니다";
  } else if (totalScore == 89) {
    return "호감가는 인상으로, 고객 응대 업무에서 좋은 평가를 받을 것입니다";
  } else if (totalScore == 88) {
    return "믿음직한 인상으로, 장기 프로젝트를 책임지기에 적합합니다";
  } else if (totalScore == 87) {
    return "친화력 있는 인상으로, 팀 협업과 고객 소통에 강점이 있습니다";
  } else if (totalScore == 86) {
    return "균형 잡힌 인상으로, 다양한 부서에서 활약할 수 있습니다";
  }
  // 85점 ~ 81점
  else if (totalScore == 85) {
    return "호감가는 인상으로, 팀 리더나 프로젝트 매니저로 성장 가능성이 높습니다";
  } else if (totalScore == 84) {
    return "안정적인 인상으로, 팀의 중추적인 역할을 맡기기에 적합합니다";
  } else if (totalScore == 83) {
    return "성실해 보이는 인상으로, 꾸준한 성과 창출이 기대됩니다";
  } else if (totalScore == 82) {
    return "진지하면서도 친근한 인상으로, 팀워크에 긍정적인 영향을 줍니다";
  } else if (totalScore == 81) {
    return "책임감 있는 인상으로, 중요한 업무를 믿고 맡길 수 있습니다";
  }
  // 80점 ~ 76점
  else if (totalScore == 80) {
    return "신뢰감 있는 인상으로, 핵심 업무를 맡기기에 적합한 지원자입니다";
  } else if (totalScore == 79) {
    return "꼼꼼해 보이는 인상으로, 세부 업무 처리에 강점이 있습니다";
  } else if (totalScore == 78) {
    return "온화한 인상으로, 팀 내 조화를 이끌어낼 수 있습니다";
  } else if (totalScore == 77) {
    return "차분한 인상으로, 분석적인 업무에서 역량을 발휘할 것입니다";
  } else if (totalScore == 76) {
    return "성실해 보이는 인상으로, 장기 근속이 기대되는 지원자입니다";
  }
  // 75점 ~ 71점
  else if (totalScore == 75) {
    return "안정적인 인상으로, 장기적으로 함께할 수 있는 지원자입니다";
  } else if (totalScore == 74) {
    return "집중력 있어 보이는 인상으로, 전문 분야에서 성장 가능성이 높습니다";
  } else if (totalScore == 73) {
    return "편안한 인상으로, 팀원들과 원활하게 협업할 수 있습니다";
  } else if (totalScore == 72) {
    return "차분한 인상으로, 위기 상황에서도 침착하게 대처할 것입니다";
  } else if (totalScore == 71) {
    return "신중해 보이는 인상으로, 정확한 업무 처리가 기대됩니다";
  }
  // 70점 ~ 66점
  else if (totalScore == 70) {
    return "무난한 인상으로, 팀 협업에 문제없이 적응할 것으로 보입니다";
  } else if (totalScore == 69) {
    return "개성 있는 인상으로, 창의적인 아이디어를 낼 수 있습니다";
  } else if (totalScore == 68) {
    return "조용한 인상으로, 집중력이 필요한 업무에 적합합니다";
  } else if (totalScore == 67) {
    return "진지한 인상으로, 연구나 분석 업무에서 강점을 보일 것입니다";
  } else if (totalScore == 66) {
    return "섬세해 보이는 인상으로, 디테일한 업무에서 역량을 발휘합니다";
  }
  // 65점 ~ 61점
  else if (totalScore == 65) {
    return "차분한 인상으로, 꾸준한 성과를 낼 수 있는 지원자입니다";
  } else if (totalScore == 64) {
    return "독립적인 인상으로, 자율적인 업무 환경에서 잘 적응할 것입니다";
  } else if (totalScore == 63) {
    return "사려 깊어 보이는 인상으로, 신중한 의사결정이 기대됩니다";
  } else if (totalScore == 62) {
    return "조용한 인상으로, 백오피스 업무에서 안정적인 성과를 낼 것입니다";
  } else if (totalScore == 61) {
    return "내성적인 인상이나, 전문 분야에서 깊이 있는 역량을 키울 수 있습니다";
  }
  // 60점 ~ 56점
  else if (totalScore == 60) {
    return "진지한 인상으로, 전문 분야에서 역량을 발휘할 수 있습니다";
  } else if (totalScore == 59) {
    return "침착한 인상으로, 분석이나 기획 업무에 적합해 보입니다";
  } else if (totalScore == 58) {
    return "독특한 인상으로, 창의적인 분야에서 가능성이 있습니다";
  } else if (totalScore == 57) {
    return "조용한 인상으로, 연구직이나 기술직에 적합해 보입니다";
  } else if (totalScore == 56) {
    return "개성 있는 인상으로, 특정 분야에서 전문성을 키울 수 있습니다";
  }
  // 55점 ~ 51점
  else if (totalScore == 55) {
    return "개성 있는 인상으로, 창의적인 업무에 강점이 있어 보입니다";
  } else if (totalScore == 54) {
    return "차분한 인상이나, 실제 성격은 면접에서 확인이 필요합니다";
  } else if (totalScore == 53) {
    return "독특한 인상으로, 면접에서 내면의 역량을 파악해볼 필요가 있습니다";
  } else if (totalScore == 52) {
    return "조용한 인상으로, 면접을 통해 커뮤니케이션 능력 확인이 필요합니다";
  } else if (totalScore == 51) {
    return "다소 경직된 인상이나, 면접에서 달라질 수 있으니 확인 권장합니다";
  }
  // 50점 ~ 46점
  else if (totalScore == 50) {
    return "독특한 인상으로, 특정 분야에서 전문성을 키울 수 있습니다";
  } else if (totalScore == 49) {
    return "면접을 통해 실제 역량과 태도를 확인해볼 필요가 있습니다";
  } else if (totalScore == 48) {
    return "사진상 인상이 실제와 다를 수 있으니 면접을 권장합니다";
  } else if (totalScore == 47) {
    return "면접에서 업무 태도와 적극성을 확인해보시길 권장합니다";
  } else if (totalScore == 46) {
    return "직접 만나 실제 역량을 파악해보시길 권장합니다";
  }
  // 45점 ~ 41점
  else if (totalScore == 45) {
    return "면접에서 커뮤니케이션 능력 확인이 필요합니다";
  } else if (totalScore == 44) {
    return "사진만으로는 판단이 어려우니 면접을 권장합니다";
  } else if (totalScore == 43) {
    return "면접을 통해 내면의 역량을 파악해보시길 권장합니다";
  } else if (totalScore == 42) {
    return "직접 만나 실제 모습을 확인해보시길 권장합니다";
  } else if (totalScore == 41) {
    return "면접에서 업무 적합성을 확인해볼 필요가 있습니다";
  }
  // 40점 이하
  else if (totalScore == 40) {
    return "사진 상태에 따라 실제와 다를 수 있으니 면접에서 확인이 필요합니다";
  } else if (totalScore >= 35) {
    return "면접을 통해 지원자의 실제 모습을 확인해보시길 권장합니다";
  } else if (totalScore >= 30) {
    return "사진 품질 문제일 수 있으니 다른 사진이나 면접으로 확인 권장합니다";
  } else if (totalScore >= 25) {
    return "사진 상태로 인해 정확한 분석이 어렵습니다. 다른 사진 권장합니다";
  } else if (totalScore >= 20) {
    return "사진 품질이나 각도 문제로 정확한 분석이 어렵습니다";
  } else {
    return "얼굴 인식에 어려움이 있어 다른 사진으로 재시도해 주세요";
  }
}

//---------------------- 기업 적합도 메시지 (기업 관점) ----------------------//

/// 기업이 지원자를 평가하는 관점의 메시지 (1점 단위 세분화)
String getWorkplaceCompatibilityMessage(int score) {
  // 100점 ~ 96점
  if (score == 100) {
    return "⭐ 완벽한 인상! 모든 면에서 균형 잡힌 이목구비와 자신감 넘치는 표정이 돋보입니다. 최고 수준의 대외 업무와 리더십 포지션에 최적입니다.";
  } else if (score == 99) {
    return "⭐ 탁월한 지원자! 뛰어난 인상과 카리스마가 느껴집니다. 중요한 고객 미팅이나 핵심 프로젝트에 완벽히 어울리는 인재입니다.";
  } else if (score == 98) {
    return "⭐ 최상위 추천! 신뢰감과 전문성이 동시에 느껴지는 인상으로, 어떤 비즈니스 상황에서도 호감을 얻을 수 있습니다.";
  } else if (score == 97) {
    return "⭐ 강력 추천 지원자! 균형 잡힌 이목구비와 밝은 인상이 첫 만남에서 강한 신뢰를 줍니다. 대외 활동에 탁월합니다.";
  } else if (score == 96) {
    return "⭐ 최상위 인재! 리더십이 느껴지는 당당한 인상으로, 핵심 포지션이나 팀장급 역할에 적합합니다.";
  }
  // 95점 ~ 91점
  else if (score == 95) {
    return "⭐ 우수 지원자! 자신감 있는 표정과 조화로운 이목구비가 고객과 파트너에게 좋은 인상을 줄 것입니다.";
  } else if (score == 94) {
    return "⭐ 뛰어난 인상! 또렷한 이목구비와 단정한 인상이 전문성을 높여줍니다. 고객 응대 업무에 적합합니다.";
  } else if (score == 93) {
    return "⭐ 추천 지원자! 친근하면서도 신뢰감 있는 인상으로, 비즈니스 미팅이 많은 업무에 적합합니다.";
  } else if (score == 92) {
    return "⭐ 호감형 인상! 밝고 긍정적인 에너지가 느껴지며, 팀 분위기를 밝게 만들 수 있는 지원자입니다.";
  } else if (score == 91) {
    return "⭐ 좋은 인상! 안정감 있고 믿음직한 인상으로, 장기적으로 함께할 동료로 적합해 보입니다.";
  }
  // 90점 ~ 86점
  else if (score == 90) {
    return "★ 우수 지원자! 균형 잡힌 인상으로 첫 만남에서 호감을 얻기 쉽습니다. 다양한 업무에 적응력이 좋아 보입니다.";
  } else if (score == 89) {
    return "★ 신뢰감 있는 인상! 차분하고 단정한 이미지로 꾸준한 성과를 기대할 수 있습니다.";
  } else if (score == 88) {
    return "★ 안정적인 지원자! 팀 내에서 믿음직한 동료가 될 것으로 예상되며, 협업 능력이 좋아 보입니다.";
  } else if (score == 87) {
    return "★ 호감가는 인상! 친근하면서도 진지한 분위기가 조화롭습니다. 팀워크에 긍정적인 영향을 줄 것입니다.";
  } else if (score == 86) {
    return "★ 추천 지원자! 성실하고 책임감 있어 보이는 인상으로, 중요한 업무를 맡기기에 적합합니다.";
  }
  // 85점 ~ 81점
  else if (score == 85) {
    return "★ 좋은 인상! 안정감 있는 분위기로 장기 근속이 기대됩니다. 팀의 핵심 인력으로 성장 가능합니다.";
  } else if (score == 84) {
    return "★ 긍정적인 지원자! 밝고 적극적인 인상으로 고객 응대 업무에서 좋은 평가를 받을 것 같습니다.";
  } else if (score == 83) {
    return "★ 믿음직한 인상! 꼼꼼하고 세심해 보이며, 세부 업무를 정확하게 처리할 것으로 예상됩니다.";
  } else if (score == 82) {
    return "★ 추천 지원자! 친근한 분위기와 전문적인 느낌이 조화롭습니다. 다양한 부서에서 활약 가능합니다.";
  } else if (score == 81) {
    return "★ 안정적인 인상! 차분하고 신중해 보여 업무 처리에 신뢰를 줄 수 있습니다.";
  }
  // 80점 ~ 76점
  else if (score == 80) {
    return "◆ 좋은 지원자! 팀 협업 시 원활한 소통이 가능해 보이며, 협동심이 강한 인상입니다.";
  } else if (score == 79) {
    return "◆ 호감형 인상! 편안하고 다가가기 쉬운 분위기로 대인관계가 원만할 것으로 예상됩니다.";
  } else if (score == 78) {
    return "◆ 성실해 보이는 인상! 꾸준하게 업무를 수행하며 조직에 기여할 수 있는 타입입니다.";
  } else if (score == 77) {
    return "◆ 안정적인 지원자! 급하지 않고 차분한 인상으로 위기 상황에서도 침착하게 대처할 것 같습니다.";
  } else if (score == 76) {
    return "◆ 신뢰감 있는 인상! 진지하고 책임감 있어 보여 맡은 일은 끝까지 해낼 타입으로 보입니다.";
  }
  // 75점 ~ 71점
  else if (score == 75) {
    return "◆ 양호한 지원자! 성실하고 꼼꼼해 보이며, 분석 업무나 세부 업무에 적합합니다.";
  } else if (score == 74) {
    return "◆ 집중력 있는 인상! 한 가지 일에 몰두하는 스타일로 전문성을 키울 수 있어 보입니다.";
  } else if (score == 73) {
    return "◆ 무난한 지원자! 조화로운 인상으로 팀 내에서 갈등 없이 잘 어울릴 것으로 예상됩니다.";
  } else if (score == 72) {
    return "◆ 차분한 인상! 사려 깊어 보이며 신중하게 의사결정을 하는 스타일로 예상됩니다.";
  } else if (score == 71) {
    return "◆ 안정적인 인상! 연구직이나 기획 업무처럼 집중력이 필요한 분야에 적합해 보입니다.";
  }
  // 70점 ~ 66점
  else if (score == 70) {
    return "○ 양호한 지원자! 진지하고 성실해 보이는 인상으로 꾸준한 업무 수행이 기대됩니다.";
  } else if (score == 69) {
    return "○ 개성 있는 인상! 독창적인 아이디어가 필요한 업무에서 강점을 발휘할 수 있습니다.";
  } else if (score == 68) {
    return "○ 무난한 지원자! 창의적인 업무나 독립적인 프로젝트에서 역량을 보일 수 있습니다.";
  } else if (score == 67) {
    return "○ 진지한 인상! 전문 분야에서 깊이 있는 성장을 할 수 있는 타입으로 보입니다.";
  } else if (score == 66) {
    return "○ 독특한 인상! 특정 분야에서 전문성을 키우면 두각을 나타낼 수 있습니다.";
  }
  // 65점 ~ 61점
  else if (score == 65) {
    return "○ 보통 지원자! 편안하고 부담 없는 인상으로 팀 내에서 조화롭게 어울릴 수 있습니다.";
  } else if (score == 64) {
    return "○ 차분한 인상! 급하지 않은 업무 스타일로 정확하게 일을 처리할 것으로 예상됩니다.";
  } else if (score == 63) {
    return "○ 섬세해 보이는 인상! 디테일이 중요한 업무에서 강점을 보일 수 있습니다.";
  } else if (score == 62) {
    return "○ 무난한 인상! 기본적인 업무 역량은 면접에서 더 확인이 필요합니다.";
  } else if (score == 61) {
    return "○ 조용한 인상! 독립적인 업무 환경에서 집중력을 발휘할 수 있어 보입니다.";
  }
  // 60점 ~ 56점
  else if (score == 60) {
    return "△ 검토 필요! 섬세하고 감수성이 풍부해 보이며, 고객 공감 능력이 필요한 업무에 적합할 수 있습니다.";
  } else if (score == 59) {
    return "△ 면접 권장! 조용하고 내성적인 인상으로, 면접에서 커뮤니케이션 능력 확인이 필요합니다.";
  } else if (score == 58) {
    return "△ 추가 확인 필요! 진지하고 깊이 있어 보이며, 전문 분야에서 역량을 발휘할 수 있습니다.";
  } else if (score == 57) {
    return "△ 면접 권장! 신중한 인상으로 분석적인 업무에 적합할 수 있으나, 면접 확인이 필요합니다.";
  } else if (score == 56) {
    return "△ 검토 필요! 개성 있는 인상으로 창의적인 분야에서 가능성이 있어 보입니다.";
  }
  // 55점 ~ 51점
  else if (score == 55) {
    return "△ 면접 권장 지원자! 독특한 개성이 있으며, 면접에서 실제 역량을 확인해보시길 권장합니다.";
  } else if (score == 54) {
    return "△ 추가 확인 필요! 차분한 인상이나 적극성은 면접에서 확인이 필요합니다.";
  } else if (score == 53) {
    return "△ 면접 권장! 조용한 인상으로 내면의 역량을 면접에서 파악해보시길 권장합니다.";
  } else if (score == 52) {
    return "△ 검토 필요! 다소 경직된 인상이나 실제 성격은 다를 수 있으니 면접 권장합니다.";
  } else if (score == 51) {
    return "△ 면접 필수! 사진상 인상과 실제가 다를 수 있으니 직접 만나보시길 권장합니다.";
  }
  // 50점 ~ 46점
  else if (score == 50) {
    return "▽ 신중한 검토 필요! 진지한 인상이나 업무 태도는 면접에서 확인이 필요합니다.";
  } else if (score == 49) {
    return "▽ 면접 권장! 다소 긴장된 인상으로 보이나, 실제 성격은 다를 수 있습니다.";
  } else if (score == 48) {
    return "▽ 추가 확인 필요! 독특한 개성이 있어 특정 분야에서 역량을 발휘할 수 있습니다.";
  } else if (score == 47) {
    return "▽ 면접 필수! 창의적인 업무 환경에서 역량을 발휘할 수 있을지 확인이 필요합니다.";
  } else if (score == 46) {
    return "▽ 신중한 검토! 사진상 인상이 실제와 다를 수 있으니 면접에서 확인 권장합니다.";
  }
  // 45점 ~ 41점
  else if (score == 45) {
    return "▽ 추가 확인 필요! 경직되어 보일 수 있는 인상이나 면접에서 달라질 수 있습니다.";
  } else if (score == 44) {
    return "▽ 면접 권장! 업무 태도와 커뮤니케이션 능력을 직접 확인해보시길 권장합니다.";
  } else if (score == 43) {
    return "▽ 신중한 검토! 조용한 인상으로 적극성은 면접에서 확인이 필요합니다.";
  } else if (score == 42) {
    return "▽ 면접 필수! 사진만으로는 판단이 어려우니 직접 만나보시길 권장합니다.";
  } else if (score == 41) {
    return "▽ 추가 확인! 면접을 통해 실제 역량과 성격을 파악해보시길 권장합니다.";
  }
  // 40점 ~ 36점
  else if (score == 40) {
    return "◇ 면접 필수! 사진만으로는 판단이 어려우며, 실제 면접에서 확인이 필요합니다.";
  } else if (score == 39) {
    return "◇ 직접 확인 권장! 사진 상의 인상이 실제와 다를 수 있습니다.";
  } else if (score == 38) {
    return "◇ 면접 권장! 면접을 통해 지원자의 실제 모습을 확인해보시길 권장합니다.";
  } else if (score == 37) {
    return "◇ 추가 확인 필요! 사진 조건에 따라 달라 보일 수 있으니 면접 권장합니다.";
  } else if (score == 36) {
    return "◇ 직접 확인 필수! 사진만으로는 정확한 판단이 어렵습니다.";
  }
  // 35점 ~ 31점
  else if (score == 35) {
    return "◇ 면접 필수! 사진 상태에 따라 인상이 달라질 수 있으니 면접 권장합니다.";
  } else if (score == 34) {
    return "◇ 직접 확인 권장! 실제 면접에서 역량과 태도를 확인해보시길 권장합니다.";
  } else if (score == 33) {
    return "◇ 면접 권장! 사진 품질 문제일 수 있으니 직접 만나보시길 권장합니다.";
  } else if (score == 32) {
    return "◇ 추가 확인! 다른 사진이나 면접을 통해 확인이 필요합니다.";
  } else if (score == 31) {
    return "◇ 직접 확인 필수! 사진상 인상이 실제와 다를 수 있습니다.";
  }
  // 30점 이하
  else if (score == 30) {
    return "※ 분석 어려움! 사진 품질 문제로 정확한 분석이 어렵습니다. 다른 사진으로 재시도 권장합니다.";
  } else if (score >= 25) {
    return "※ 분석 제한! 얼굴 인식에 어려움이 있습니다. 정면 사진으로 재시도해 주세요.";
  } else if (score >= 20) {
    return "※ 분석 불가! 사진 품질이나 각도 문제로 정확한 분석이 어렵습니다.";
  } else if (score >= 15) {
    return "※ 재촬영 권장! 더 선명한 정면 사진으로 다시 분석해 주세요.";
  } else if (score >= 10) {
    return "※ 사진 교체 필요! 얼굴이 명확히 보이는 사진으로 재시도해 주세요.";
  } else {
    return "※ 분석 실패! 얼굴 인식이 되지 않았습니다. 다른 사진으로 시도해 주세요.";
  }
}

/// 기존 호환성을 위한 함수 (deprecated, 새 함수 사용 권장)
String getPersonalityMessageByTotal(int score) {
  return getWorkplaceCompatibilityMessage(score);
}
