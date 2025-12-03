// middleware/ip_whitelist.js - IP 화이트리스트 미들웨어

/**
 * 특정 IP에서만 접근을 허용하는 미들웨어
 * .env 파일에 ADMIN_WHITELIST_IPS 환경변수로 설정
 * 예: ADMIN_WHITELIST_IPS=127.0.0.1,::1,192.168.1.100
 */

function ipWhitelist(req, res, next) {
  // 클라이언트 IP 추출
  const clientIp = req.ip ||
                   req.connection.remoteAddress ||
                   req.socket.remoteAddress ||
                   (req.headers['x-forwarded-for'] || '').split(',')[0].trim();

  // 환경변수에서 허용된 IP 목록 가져오기 (쉼표로 구분)
  const whitelist = (process.env.ADMIN_WHITELIST_IPS || '127.0.0.1,::1').split(',').map(ip => ip.trim());

  // 개발 환경에서는 모든 IP 허용 (선택사항)
  if (process.env.NODE_ENV === 'development') {
    // 개발 모드 로그는 DEBUG_ADMIN=true일 때만 출력 (중복 로그 방지)
    if (process.env.DEBUG_ADMIN === 'true') {
      console.log(`[ADMIN] 개발 모드: ${clientIp} 접근 허용`);
    }
    return next();
  }

  // IP 확인 (IPv6 localhost도 체크)
  const normalizedIp = clientIp.replace('::ffff:', ''); // IPv4-mapped IPv6 주소 정규화

  if (whitelist.includes(normalizedIp) || whitelist.includes(clientIp)) {
    console.log(`[ADMIN] ✅ 허용된 IP: ${clientIp}`);
    return next();
  }

  // 접근 거부
  console.warn(`[ADMIN] ❌ 차단된 IP: ${clientIp}`);
  return res.status(403).json({
    error: 'Access Denied',
    message: '이 페이지에 접근할 권한이 없습니다.',
    ip: clientIp
  });
}

module.exports = ipWhitelist;
