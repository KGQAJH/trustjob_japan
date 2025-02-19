import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({Key? key}) : super(key: key);

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  File? _image;
  final _picker = ImagePicker();

  /// ML Kit Face Detector 인스턴스
  /// enableTracking, enableClassification, enableLandmarks, enableContours
  /// 를 활성화하여 정확도와 세분화된 정보 확보
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true, // 웃음 확률, 눈 개폐 확률
      enableTracking: true, // TrackingId
      enableLandmarks: true, // 랜드마크 (눈, 코, 귀, 볼 등)
      enableContours: true, // 윤곽선 (눈, 입술 등)
      minFaceSize: 0.15, // 예: 얼굴이 사진의 15% 이상 크기일 때만 감지
      performanceMode: FaceDetectorMode.accurate, // 정확도 우선 모드
    ),
  );

  /// 얼굴 정보(최종 결과) 보관
  Face? _finalFace; // 10회 반복 후 최종 얼굴
  int? _bestScore; // 최고 점수
  double? _averageScore; // 평균 점수

  /// 이미지 선택
  Future<void> _getImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);

        // 이전 결과 초기화
        _finalFace = null;
        _bestScore = null;
        _averageScore = null;
      });
    }
  }

  /// 얼굴 감지를 한 번 실행
  Future<Face?> _detectFaceOneShot() async {
    if (_image == null) return null;
    try {
      final inputImage = InputImage.fromFile(_image!);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isNotEmpty) {
        // 예시로 첫 번째 얼굴만 사용
        return faces.first;
      }
    } catch (e) {
      debugPrint('얼굴 감지 오류: $e');
    }
    return null;
  }

  /// 얼굴 감지를 N번 반복 → 최고 점수 및 평균 점수 계산
  Future<void> _detectFacesMultipleTimes(int times) async {
    if (_image == null) return;

    List<int> scores = [];
    Face? bestFace; // 최고 점수의 얼굴

    for (int i = 0; i < times; i++) {
      final face = await _detectFaceOneShot();
      if (face != null) {
        final result = calculateFortuneScore(face);
        final score = result['totalScore'] as int;
        scores.add(score);

        // 최고 점수 갱신
        if (bestFace == null || score > (_bestScore ?? -1)) {
          bestFace = face;
          _bestScore = score;
        }
      }
    }

    if (scores.isNotEmpty) {
      // 평균 점수 계산
      final sum = scores.reduce((a, b) => a + b);
      _averageScore = sum / scores.length;

      // 최고 점수의 얼굴 보관
      _finalFace = bestFace;
    }

    setState(() {});
  }

  @override
  void dispose() {
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bestScoreText = _bestScore != null ? '최고 점수: $_bestScore' : '';
    final avgScoreText = _averageScore != null
        ? '평균 점수: ${_averageScore!.toStringAsFixed(1)}'
        : '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Detection (0~100 관상 점수)'),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            children: [
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _getImage,
                child: const Text('갤러리에서 이미지 선택'),
              ),
              const SizedBox(height: 20),
              if (_image != null) ...[
                Image.file(
                  _image!,
                  width: 300,
                  height: 300,
                  fit: BoxFit.cover,
                ),
                const SizedBox(height: 20),

                /// "얼굴 감지하기(반복)" 버튼
                ElevatedButton(
                  onPressed: () async {
                    // 예: 10회 반복
                    await _detectFacesMultipleTimes(50);
                  },
                  child: const Text('얼굴 감지하기 (10회 반복)'),
                ),
                const SizedBox(height: 20),

                // 결과 표시
                if (_finalFace != null) ...[
                  Text(bestScoreText),
                  Text(avgScoreText),
                  const SizedBox(height: 10),
                  // 최종 얼굴 위젯 표시
                  _FaceInfoWidget(face: _finalFace!),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 얼굴 하나의 정보를 표시하는 위젯
class _FaceInfoWidget extends StatelessWidget {
  final Face face;
  const _FaceInfoWidget({Key? key, required this.face}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 점수 계산
    final result = calculateFortuneScore(face);

    final totalScore = result['totalScore'] as int;
    final comment = _getPersonalityMessageByTotal(totalScore);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        children: [
          Text(
            '최종 관상 점수(0~100): $totalScore',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            '한줄평 (100자 내): $comment',
            style: const TextStyle(fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const Divider(),
        ],
      ),
    );
  }
}

/// 5개 항목(얼굴형, 눈, 코, 입술, 귀) 각 0~20점 → 합산 0~100
Map<String, dynamic> calculateFortuneScore(Face face) {
  // 얼굴형 점수(0~20)
  double faceShapeScore = _calcFaceShapeScore(face);

  // 눈 점수(0~20)
  double eyesScore = _calcEyesScore(face);

  // 코 점수(0~20)
  double noseScore = _calcNoseScore(face);

  // 입술 점수(0~20)
  double lipsScore = _calcLipsScore(face);

  // 귀 점수(0~20)
  double earsScore = _calcEarScore(face);

  double totalScore =
      faceShapeScore + eyesScore + noseScore + lipsScore + earsScore;
  if (totalScore > 100.0) totalScore = 100.0; // 안전 처리

  int finalScore = totalScore.round();

  final comment = _getPersonalityMessageByTotal(finalScore);

  return {
    'faceShapeScore': faceShapeScore,
    'eyesScore': eyesScore,
    'noseScore': noseScore,
    'lipsScore': lipsScore,
    'earsScore': earsScore,
    'totalScore': totalScore.round(),
    'comment': comment, // 한줄평
  };
}

/// (예시) 얼굴형 점수: boundingBox 비율 등으로 0~20
double _calcFaceShapeScore(Face face) {
  final box = face.boundingBox;
  final width = box.width;
  final height = box.height;
  // 단순 예: width와 height가 비슷하면 높은 점수
  final ratio = width / height; // 1에 가까울수록 좋다고 가정
  final diff = (ratio - 1).abs();
  double score = (1.0 - diff) * 20.0;
  if (score < 0) score = 0;
  if (score > 20) score = 20;
  return score;
}

/// (예시) 눈 점수: 윤곽점 개수 등으로 0~20
double _calcEyesScore(Face face) {
  final leftContour = face.contours[FaceContourType.leftEye];
  final rightContour = face.contours[FaceContourType.rightEye];
  if (leftContour == null || rightContour == null) return 10.0; // 중간값

  final leftCount = leftContour.points.length;
  final rightCount = rightContour.points.length;
  double avg = (leftCount + rightCount) / 2.0;
  // 윤곽점이 많으면 (눈이 큰 편이라 가정) 점수↑
  double score = avg;
  if (score > 20) score = 20;
  return score;
}

/// (예시) 코 점수: noseBase 위치 + 임의 로직
double _calcNoseScore(Face face) {
  final nose = face.landmarks[FaceLandmarkType.noseBase];
  if (nose == null) return 10.0;

  final box = face.boundingBox;
  final centerX = box.left + box.width / 2;
  final centerY = box.top + box.height / 2;
  final dx = (nose.position.x - centerX).abs();
  final dy = (nose.position.y - centerY).abs();
  final dist = dx + dy;

  final maxDist = box.width + box.height;
  double ratio = 1.0 - (dist / maxDist);
  double score = ratio * 20.0;
  if (score < 0) score = 0;
  if (score > 20) score = 20;
  return score;
}

/// (예시) 입술 점수: upperLipTop, lowerLipBottom 윤곽점 개수 등
double _calcLipsScore(Face face) {
  final up = face.contours[FaceContourType.upperLipTop];
  final low = face.contours[FaceContourType.lowerLipBottom];
  if (up == null || low == null) return 10.0;
  double totalPoints = (up.points.length + low.points.length).toDouble();
  double score = totalPoints;
  if (score > 20) score = 20;
  return score;
}

/// (예시) 귀 점수: ML Kit에서 직접 귀를 제공하진 않으므로 임의 로직 or 난수
double _calcEarScore(Face face) {
  return Random().nextDouble() * 20.0;
}

/// 최종 코멘트 (점수 1~100). “동물형” + “얼굴형 대비 밸런스” + “성향/성격”
String _getPersonalityMessageByTotal(int score) {
  // 1~100 범위로 제한
  final s = score.clamp(1, 100);

  switch (s) {
    case 1:
      return "1점: 토끼형으로 둥근 눈, 낮은 코, 얇은 입술이 조합된 편. 관상학상 소극적이지만 순하고 온순한 성향을 지녔어요.";
    case 2:
      return "2점: 강아지형 눈이 크지만 코가 낮아 투박해 보임. 밝은 인상이나 감정 표현이 서툴러 대인관계에서 종종 망설일 듯해요.";
    case 3:
      return "3점: 고양이형이라 눈꼬리가 예리하나 코가 작고 볼 살짝 통통. 신중하고 예민해도 호기심 많아 쉽게 친해질 수 있습니다.";
    case 4:
      return "4점: 호랑이형으로 길쭉한 얼굴에 오똑한 코가 돋보이나 입술 얇아 차가움 주의. 결단력 좋지만 고집이 강할 수 있어요.";
    case 5:
      return "5점: 사슴형으로 가늘고 긴 이목구비며 볼이 좁고 입술 얇음. 차분하며 섬세한 성격이라 주변 신뢰를 받는 유형입니다.";
    case 6:
      return "6점: 곰형에 둥근 얼굴, 작은 눈과 두툼한 입술이라 푸근. 관상학상 온화하지만 결단이 느려 기회를 놓칠 수도 있어요.";
    case 7:
      return "7점: 여우형 실루엣에 날카로운 눈, 좁은 볼, 얇은 입술. 영리하고 민첩하나 다소 예민해 주변 피로를 줄 필요 있습니다.";
    case 8:
      return "8점: 판다형, 통통한 볼과 중간 코가 착해 보이지만 눈 작아 피곤한 느낌. 순하나 활력이 적어 동기 부여가 중요해요.";
    case 9:
      return "9점: 늑대형으로 각진 얼굴, 깊은 눈, 도톰한 입술이 특징. 용맹하고 추진력 있지만 예민함도 강해 경계심이 높습니다.";
    case 10:
      return "10점: 토끼형이지만 코가 커 균형 어긋남. 순하고 부드러운 인상이 관상학상 재물복 기대 가능, 더 웃으면 호감도 상승!";

    case 11:
      return "11점: 강아지형으로 눈 크고 코 낮아 귀여우나 입술 얇아 표현이 적음. 착하고 충성심 강해도 속내 드러내긴 어려울 듯.";
    case 12:
      return "12점: 고양이형 턱선에 높고 작은 코, 볼 좁아 도도해 보임. 자존심 강하지만 호기심 넘쳐 친화력도 은근히 좋습니다.";
    case 13:
      return "13점: 호랑이형 눈매, 입술 도톰, 광대 살짝 나옴. 활달하고 과감하지만 성급해 보일 수 있으니 차분함이 필요합니다.";
    case 14:
      return "14점: 사슴형이라 길고 날렵한 코, 얇은 입술이 특징. 차분하고 배려심 깊어 주변 신뢰받지만 적극성은 다소 부족해요.";
    case 15:
      return "15점: 곰형으로 볼 넓고 낮은 코, 얇은 입술. 온화하지만 결단력 떨어져 망설임 많을 수 있어, 자신감 키우면 좋습니다.";
    case 16:
      return "16점: 여우형, 예리한 눈에 코 작고 입술 중간. 영리하지만 예민함 커 피로 누적 주의. 웃음 늘리면 호감 상승 효과!";
    case 17:
      return "17점: 판다형, 통통 볼과 오똑한 코가 귀여운 편. 착하나 무표정하면 피곤해 보일 수 있으니 웃음 관리가 중요합니다.";
    case 18:
      return "18점: 늑대형, 각진 턱과 깊은 눈으로 강인해 보임. 추진력 뛰어나지만 경계심도 커서 친해지기까진 시간 걸릴 듯해요.";
    case 19:
      return "19점: 토끼형이지만 입술 도톰하고 볼은 좁아 독특. 순하고 다정하며 관상학상 재치도 있어 주변 분위기 밝히는 편입니다.";
    case 20:
      return "20점: 강아지형 얼굴, 둥근 눈·낮은 코·얇은 입술. 정 많고 충성심 강하나 감정 과잉 시 흥분 빨라 주의 필요하네요.";

    case 21:
      return "21점: 고양이형, 날카로운 눈매·얇은 입술로 세련됨. 냉정해 보이지만 호기심 많아 친화력은 의외로 나쁘지 않습니다.";
    case 22:
      return "22점: 호랑이형, 광대 도드라지고 코 높음. 과감하고 승부욕 강하지만 급해 보여 갈등도 종종 일어날 수 있습니다.";
    case 23:
      return "23점: 사슴형이지만 코 낮고 볼이 둥글어 순해 보임. 조용하고 깊이 있는 편이라, 배려로 사람들 신뢰를 얻습니다.";
    case 24:
      return "24점: 곰형, 폭 넓은 얼굴·작은 눈·입술 중간 두께. 외유내강이라 묵묵히 노력하지만 결정 속도는 느릴 수 있어요.";
    case 25:
      return "25점: 여우형인데 코 낮고 입술 얇아 차가운 인상. 영리하지만 예민해 번아웃 주의. 웃음이 늘면 따뜻함도 전해져요.";
    case 26:
      return "26점: 판다형, 볼 통통하고 코는 적당. 순하고 헌신적이지만 의욕 오래 안 가니 꾸준한 동기 부여가 필요하겠어요.";
    case 27:
      return "27점: 늑대형, 갸름한 턱·또렷한 눈으로 카리스마. 입술 얇아 차분함 부족해 보이지만 성취욕 강해 성과 낼 수 있습니다.";
    case 28:
      return "28점: 토끼형, 코가 높고 입술 도톰한 색다른 조합. 순박함 속에 재물복 기대되는 관상이라 미소 늘리면 호감도↑.";
    case 29:
      return "29점: 강아지형, 큰 눈·넓은 볼·코 중간. 인정 많고 감정 풍부하나 기복 커서 주변에 피곤함 줄 수 있으니 주의해요.";
    case 30:
      return "30점: 고양이형, 예리한 눈·얇은 입술로 시크. 창의적이지만 예민해 갈등 생길 수 있어요. 부드러운 표정이 도움됩니다.";

    case 31:
      return "31점: 호랑이형, 광대 살짝 나오고 코 중간 높이. 리더십 강하나 성급해 보일 수 있어 신중함 키우면 더 성장합니다.";
    case 32:
      return "32점: 사슴형이지만 얼굴 길이 짧아 차분. 은은히 주변을 보살피는 성격이라 신뢰를 쌓지만 다소 소극적일 수도 있어요.";
    case 33:
      return "33점: 곰형, 폭 넓은 이마와 코가 큰 편. 부드럽고 너그러운 인상이지만 결단이 늦어 기회를 놓칠 위험도 있습니다.";
    case 34:
      return "34점: 여우형이지만 코가 낮고 입술 도톰해 양면 매력. 민첩하면서도 정이 많아 주변 호감도 상승 기대해볼 만합니다.";
    case 35:
      return "35점: 판다형, 볼 전체가 통통하고 눈 작음. 귀여운 이미지지만 적극성 부족해 기회가 지나갈 수 있으니 주의 요망.";
    case 36:
      return "36점: 늑대형, 각진 턱에 깊은 눈. 추진력 있지만 완고해 보일 수 있어요. 포용력 키우면 리더로서 인정받을 듯합니다.";
    case 37:
      return "37점: 토끼형 얼굴이나 코 오똑·입술 얇아 혼합형. 따뜻함과 세련됨 함께 갖춰 무난히 호감 얻는 관상이군요.";
    case 38:
      return "38점: 강아지형, 큰 눈·볼 통통·코 중간. 착하지만 감성적이라 상처받기 쉬움. 웃음 유지해 긍정 에너지 살리세요.";
    case 39:
      return "39점: 고양이형, 날카로운 눈썹·좁은 볼·입술 중간. 시크해 보이나 재치와 호기심 많아 친해지면 매력적이랍니다.";
    case 40:
      return "40점: 호랑이형, 광대+길쭉한 코가 강렬. 주도적이나 급해 보여 갈등 가능성 있음. 여유 있는 태도로 협력 도모하세요.";

    case 41:
      return "41점: 사슴형, 길고 가는 윤곽에 코 납작. 차분하고 인내심 많아 신뢰 쌓지만 느린 결정 탓에 기회 놓칠 수 있으니 주의.";
    case 42:
      return "42점: 곰형, 넓은 이마와 작은 눈, 코 큰 편이라 투박. 온순하지만 결단에 오래 걸려 주변이 답답해할 수도 있어요.";
    case 43:
      return "43점: 여우형, 예리한 윤곽과 얇은 입술. 민첩하나 감수성 높아 쉽게 지칠 수 있음. 틈틈이 휴식 권장됩니다.";
    case 44:
      return "44점: 판다형, 볼 통통·눈꼬리 살짝 올라가 착하지만 활력 적음. 헌신적이지만 스스로 에너지를 챙기는 게 중요해요.";
    case 45:
      return "45점: 늑대형, 선명한 이목구비로 강렬. 열정적이지만 예민해 갈등 유발 가능성. 소통 능력 키워야 원만해질 듯합니다.";
    case 46:
      return "46점: 토끼형, 둥근 볼에 낮은 코, 입술 중간 두께. 친근하지만 추진력 약해 주도성 떨어질 수 있어요.";
    case 47:
      return "47점: 강아지형, 큰 눈과 약간 낮은 코, 볼 중간. 애정 풍부하나 감정 기복 심해 주변에 피곤함 줄 수도 있습니다.";
    case 48:
      return "48점: 고양이형, 예리한 눈·좁은 볼·코 높아 도시적. 섬세하고 자기주장 강하지만 웃음으로 부드러움 더하면 좋아요.";
    case 49:
      return "49점: 호랑이형, 광대와 코가 도드라져 공격적 이미지. 리더십 뛰어나나 독선 경계해야 갈등 없이 성취 가능합니다.";
    case 50:
      return "50점: 사슴형, 길쭉한 얼굴에 얇은 입술·코 낮음. 여유롭고 온화하나 적극성 떨어져 기회 놓칠 수도 있으니 유의해요.";

    case 51:
      return "51점: 곰형, 넓은 이마와 작은 눈으로 푸근. 관대하지만 추진력 약할 수 있어 과감한 결정이 필요할 때가 있겠네요.";
    case 52:
      return "52점: 여우형, 날카로운 턱선·얇은 입술로 예민해 보임. 민첩하나 지나친 신중 탓에 결정 지연 주의가 필요합니다.";
    case 53:
      return "53점: 판다형, 볼 통통·코 적당해 균형은 무난. 착하고 순하나 열정이 길게 유지되지 않아 동기 부여가 중요합니다.";
    case 54:
      return "54점: 늑대형, 각지고 긴 턱·눈매 깊어 강인. 승부욕 강해 성공 가능성 크지만 대인관계 배려도 필요하답니다.";
    case 55:
      return "55점: 토끼형, 둥근 눈·낮은 코·볼 좁아 순수. 관상학상 온화하나 용기가 부족해 새로운 도전 망설일 수 있어요.";
    case 56:
      return "56점: 강아지형, 큰 눈·중간 코·볼 약간 통통. 밝고 충성심 높지만 감정 폭 커 주변 피곤하게 할 가능성 있으니 주의.";
    case 57:
      return "57점: 고양이형, 예리한 눈·얇은 입술로 냉정미. 독립적이지만 팀플 시 충돌 가능. 부드러운 태도가 협력에 도움됩니다.";
    case 58:
      return "58점: 호랑이형, 광대+코 높아 강렬. 결단력 좋으나 독선적 평도. 타인 의견 존중하면 크게 성장 가능하겠네요.";
    case 59:
      return "59점: 사슴형, 길쭉한 윤곽과 얇은 입술로 온화. 은근히 고집 있어 한 번 결심하면 끈기 있게 밀고 나가는 성향입니다.";
    case 60:
      return "60점: 곰형, 볼 넓고 코 중간 높이로 안정감. 온화해 대인관계 무난하지만 결단력은 느려 기회를 놓칠 우려도 있어요.";

    case 61:
      return "61점: 여우형, 날카로운 턱선과 얇은 입술이 도회적. 영리하지만 예민해 스트레스가 쉽게 쌓일 수 있으니 주의합니다.";
    case 62:
      return "62점: 판다형, 둥근 볼·코 중간 높이로 귀여움. 착하지만 체력 한계 빨라 꾸준한 컨디션 관리가 성공 열쇠일 듯해요.";
    case 63:
      return "63점: 늑대형, 선명한 이목구비에 카리스마. 대담하지만 예민함도 강해 갈등 조정 능력 키우면 큰 성취 이룰 수 있어요.";
    case 64:
      return "64점: 토끼형, 동그란 눈·코 작고 입술 중간. 협조적이고 다정하나 자주 망설이는 편이라 과감함이 약간 부족합니다.";
    case 65:
      return "65점: 강아지형, 큰 눈·적당한 코·넓은 볼로 귀염+신뢰감. 활발하지만 감정 폭 커 주위 배려도 필수랍니다.";
    case 66:
      return "66점: 고양이형, 예리한 눈·좁은 볼이라 도시적. 냉정해 보이지만 내면은 감수성 풍부, 소통 노력하면 호감도↑.";
    case 67:
      return "67점: 호랑이형, 광대 도드라지고 코 중간 높이. 과감한 리더지만 독단 우려, 타인 존중하면 더 큰 성공 기대됩니다.";
    case 68:
      return "68점: 사슴형, 길고 부드러운 윤곽에 얇은 입술. 온화하나 행동 느려 답답함 줄 수 있으니 결단력 키우면 좋아요.";
    case 69:
      return "69점: 곰형, 볼 넓고 코 낮아 푸근. 따뜻하지만 결정이 늦어 기회 놓치기 쉬움. 자신감 높여 과감함을 발휘해보세요.";
    case 70:
      return "70점: 여우형, 날렵한 턱선·얇은 입술로 민첩. 똑똑하고 판단 빠르지만 예민해 소통 시 부드러운 태도 필요합니다.";

    case 71:
      return "71점: 판다형, 통통한 볼·작은 눈으로 다정함. 열정 오래 못 가지만 주변과 협력해 단점을 보완하면 안정적 성취 가능.";
    case 72:
      return "72점: 늑대형, 각진 턱·깊은 눈으로 카리스마. 과감히 앞서길 좋아해 성과가 크나, 주위 의견 무시하면 충돌 생길 수 있어요.";
    case 73:
      return "73점: 토끼형, 둥근 눈·낮은 코·좁은 볼. 순수하나 소극적이라 성장 기회 놓치지 않도록 적극적인 자세가 요구됩니다.";
    case 74:
      return "74점: 강아지형, 큰 눈·볼 넓고 코 중간. 인정 많고 활발해 주변 호감도 높으나 감정 조절 실패 시 피곤함 야기 가능.";
    case 75:
      return "75점: 고양이형, 예리한 눈매·가는 턱선으로 세련. 자기주장 뚜렷하나 섬세함 덕에 팀 내 중요한 역할 맡을 수 있어요.";
    case 76:
      return "76점: 호랑이형, 길쭉한 얼굴에 코 높아 리더 기질. 결단력 뛰어나나 독단으로 비칠 수 있으니 배려 심이 필요합니다.";
    case 77:
      return "77점: 사슴형, 길고 부드러운 윤곽에 얇은 입술. 차분하고 성실해 신뢰도 높으나 외로움 잘 타니 정서 관리가 중요해요.";
    case 78:
      return "78점: 곰형, 볼 넓고 코 중간, 입술 두꺼워 포근. 온화한 리더십 좋지만 우유부단함 주의해야 성과로 이어집니다.";
    case 79:
      return "79점: 여우형, 날카로운 라인·얇은 입술로 지적. 빠른 판단 장점이나 예민함이 충돌 야기. 충분한 휴식이 필수입니다.";
    case 80:
      return "80점: 판다형, 통통한 볼과 중간 코가 귀염. 착하고 소탈해 인심 얻지만 의욕이 빨리 식어 지속력이 관건이에요.";

    case 81:
      return "81점: 늑대형, 각지고 세련된 턱. 뜨거운 열정과 추진력 있지만 대인관계에서 융통성 키우면 더 큰 발전 가능해요.";
    case 82:
      return "82점: 토끼형, 둥근 볼·낮은 코·입술 중간 두께. 협조적이고 다정하며 관상학상 사람 모으는 매력도 지녔습니다.";
    case 83:
      return "83점: 강아지형, 큰 눈·코 비율이 좋아 친화력 높음. 정 많고 밝아 주위 신뢰 크게 얻는 유형으로 발전 가능성이 커요.";
    case 84:
      return "84점: 고양이형, 예리한 눈+가는 턱이 도시적. 독립적이지만 감수성 있어 조화 이루면 인기와 성취 모두 기대돼요.";
    case 85:
      return "85점: 호랑이형, 광대와 코가 높아 존재감 강함. 결단력 탁월하지만 독단만 주의하면 원하는 목표 대부분 이룰 듯합니다.";
    case 86:
      return "86점: 사슴형, 길고 날렵한 윤곽에 얇은 입술. 우아하고 성실해 신뢰도 높으나 추진력 부족해 보완 시 더 큰 성취 가능.";
    case 87:
      return "87점: 곰형, 넓은 볼과 중간 코, 입술 약간 두툼. 포근한 인상으로 사람 모으고 결단 느리지만 관대해 리더십 인정받아요.";
    case 88:
      return "88점: 여우형, 날카로운 라인+얇은 입술로 영리. 민첩하고 섬세해 문제 해결 능력 뛰어나나 피로가 누적되기 쉬워요.";
    case 89:
      return "89점: 판다형, 통통 볼·작은 눈이 귀여우나 코 낮아 무던함이 먼저. 배려심 많아 사랑받고 관상학상 인덕도 좋습니다.";
    case 90:
      return "90점: 늑대형, 강렬한 이목구비로 눈에 띔. 열정 넘치고 애정 깊어 인맥 탄탄, 다만 소통에 소홀하면 마찰이 생길 수 있어요.";

    case 91:
      return "91점: 토끼형, 큰 눈·코 적당·입술 중간으로 균형감. 착하지만 고집 있어 갈등 생길 수 있으니 유연함이 중요합니다.";
    case 92:
      return "92점: 강아지형, 눈 크고 코 높아 매력적. 친화력 좋고 밝아 리더십 발휘 가능하지만 감정 기복 관리가 성패 좌우해요.";
    case 93:
      return "93점: 고양이형, 예리한 눈+가는 턱 라인으로 독립적. 창의력 뛰어나나 예민성 조절 못 하면 스트레스가 많을 듯합니다.";
    case 94:
      return "94점: 호랑이형, 광대+코 조화로 포스 충만. 결단력 탁월하지만 타인 의견 존중 시 더 큰 성취 기대, 독단만 조심하세요.";
    case 95:
      return "95점: 사슴형, 길고 우아한 얼굴에 얇은 입술. 신중하고 배려심 많아 주위 신뢰 최상급, 단 과감성은 부족할 수 있습니다.";
    case 96:
      return "96점: 곰형, 둥근 볼+오똑한 코가 포근함+리더십 겸비. 온정적이며 추진력도 높아 다방면에서 인정받을 관상이네요.";
    case 97:
      return "97점: 여우형, 날카로운 윤곽+얇은 입술로 민첩·똑똑. 성과 기대 크나 휴식 병행 필수, 번아웃에 특히 주의해야 해요.";
    case 98:
      return "98점: 판다형, 통통 볼+중간 코+작은 눈이 부드러운 인상. 헌신적이고 사랑받지만 체력 보강으로 안정감 키우길 권장합니다.";
    case 99:
      return "99점: 늑대형, 강렬한 이목구비로 리더 기질 최고. 대범하고 열정적이나 소통 노력 필수. 주위와 조화 이뤄야 성공 확실!";
    case 100:
      return "100점: 토끼형이지만 볼과 코가 커 독특한 조화. 순하며 재물복도 있어 관상학상 대인관계와 성취 모두 뛰어날 상이군요.";

    default:
      return "예상치 못한 점수입니다. (1~100 범위를 벗어남)";
  }
}
