/**
 * ✅ 앱 버전 체크 미들웨어
 * - 클라이언트 앱의 버전이 최소 요구 버전보다 낮으면 업데이트 요청
 * - 헤더에서 app-version을 읽어서 비교
 */

// 최소 요구 버전 설정
const MINIMUM_APP_VERSION = '1.5.2';
const MINIMUM_BUILD_NUMBER = 9; // +9

/**
 * 버전 문자열을 숫자 배열로 변환
 * 예: "1.5.2" -> [1, 5, 2]
 */
function parseVersion(versionString) {
  if (!versionString) return [0, 0, 0];

  // "1.5.2+9" 형식에서 "+9" 부분 제거
  const versionPart = versionString.split('+')[0];

  return versionPart.split('.').map(num => parseInt(num) || 0);
}

/**
 * 빌드 번호 추출
 * 예: "1.5.2+9" -> 9
 */
function parseBuildNumber(versionString) {
  if (!versionString) return 0;

  const parts = versionString.split('+');
  if (parts.length < 2) return 0;

  return parseInt(parts[1]) || 0;
}

/**
 * 버전 비교 함수
 * @returns {number}
 *   - clientVersion < minimumVersion: 음수
 *   - clientVersion === minimumVersion: 0
 *   - clientVersion > minimumVersion: 양수
 */
function compareVersions(clientVersion, minimumVersion) {
  const client = parseVersion(clientVersion);
  const minimum = parseVersion(minimumVersion);

  for (let i = 0; i < 3; i++) {
    if (client[i] < minimum[i]) return -1;
    if (client[i] > minimum[i]) return 1;
  }

  return 0;
}

/**
 * 버전 체크 미들웨어
 */
function checkAppVersion(req, res, next) {
  // 헤더에서 앱 버전 가져오기
  const clientVersion = req.headers['app-version'] || req.headers['x-app-version'];

  // ✅ 버전 헤더가 없으면 구버전으로 간주하고 차단
  if (!clientVersion) {
    console.warn('🚫 [Version Check] 앱 버전 헤더 없음 → 구버전으로 간주하여 차단');

    return res.status(426).json({
      success: false,
      error: 'APP_UPDATE_REQUIRED',
      message: '앱 업데이트가 필요합니다. 최신 버전으로 업데이트해 주세요.',
      current_version: 'unknown',
      minimum_version: `${MINIMUM_APP_VERSION}+${MINIMUM_BUILD_NUMBER}`,
      update_required: true
    });
  }

  // 버전 비교
  const versionCompare = compareVersions(clientVersion, MINIMUM_APP_VERSION);
  const clientBuildNumber = parseBuildNumber(clientVersion);

  // 버전이 낮거나, 버전은 같지만 빌드 번호가 낮은 경우
  if (versionCompare < 0 || (versionCompare === 0 && clientBuildNumber < MINIMUM_BUILD_NUMBER)) {
    console.warn(`🚫 [Version Check] 구버전 앱 접근 차단: ${clientVersion} < ${MINIMUM_APP_VERSION}+${MINIMUM_BUILD_NUMBER}`);

    return res.status(426).json({
      success: false,
      error: 'APP_UPDATE_REQUIRED',
      message: '앱 업데이트가 필요합니다. 최신 버전으로 업데이트해 주세요.',
      current_version: clientVersion,
      minimum_version: `${MINIMUM_APP_VERSION}+${MINIMUM_BUILD_NUMBER}`,
      update_required: true
    });
  }

  // 버전 체크 통과
  console.log(`✅ [Version Check] 앱 버전 확인: ${clientVersion}`);
  next();
}

module.exports = checkAppVersion;
