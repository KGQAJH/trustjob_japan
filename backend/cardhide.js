// routes/visibility.js
const express = require('express');
const router = express.Router();
const db = require("./db");

// 공통 유효성 검사
function normalizeActor(actorType) {
  if (actorType === 'user' || actorType === 'corp') return actorType;
  return null;
}
function toInt(v) {
  const n = Number(v);
  return Number.isNaN(n) ? null : n;
}

// 내부 유틸
async function updateVisibility({ actorType, id, visible }) {
  const hidden = visible ? 0 : 1; // visible:true → 0, false → 1
  if (actorType === 'user') {
    await db.query('UPDATE users SET profile_hidden=? WHERE id=?', [hidden, id]);
  } else {
    await db.query('UPDATE company SET profile_hidden=? WHERE id=?', [hidden, id]);
  }
}
async function fetchHidden({ actorType, id }) {
  const table = actorType === 'user' ? 'users' : 'company';
  const [rows] = await db.query(
    `SELECT COALESCE(profile_hidden,0) AS hidden FROM ${table} WHERE id=?`,
    [id]
  );
  if (!rows.length) return null;
  return rows[0].hidden;
}

/* =========================================================
 *  공개/비공개 토글 (유저/기업 공용)
 *  POST /matching_user_corp/self_visibility
 *  body: { actorType: 'user'|'corp', id: number, visible: boolean, reason?: string }
 * ========================================================= */
router.post('/self_visibility', async (req, res) => {
  try {
    const actorType = normalizeActor(req.body?.actorType);
    const id = toInt(req.body?.id);
    const visible = req.body?.visible === true;

    if (!actorType || id == null || typeof req.body?.visible !== 'boolean') {
      return res.status(400).json({ ok: false, message: "actorType('user'|'corp'), id(숫자), visible(boolean) 필요" });
    }
    
        // 🔒 사용자가 "숨기기(visible=false)"를 시도할 때, 활성 광고 유효기간이 남아 있으면 차단
    if (actorType === 'user' && visible === false) {
      // KST(UTC+09:00) 기준 현재 시각
      // 주의: MySQL TIMESTAMP는 세션 타임존 영향을 받습니다. 안전하게 KST로 변환해 비교합니다.
      const [ads] = await db.query(
        `
        SELECT COUNT(*) AS cnt
        FROM user_active_ads
        WHERE user_id = ?
          AND expires_at IS NOT NULL
          AND expires_at > CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+09:00')
        `,
        [id]
      );
      if (ads[0]?.cnt > 0) {
        return res.status(409).json({
          ok: false,
          code: 'ACTIVE_AD',
          message: '유효기간이 남은 광고가 있어 카드를 숨길 수 없습니다.',
        });
      }
    }

        // 🔒 기업: 숨기기(visible=false) 시, KST 기준 만료 안 된 광고가 있으면 차단
    if (actorType === 'corp' && visible === false) {
      const [ads] = await db.query(
        `
        SELECT COUNT(*) AS cnt
        FROM corp_active_ads
        WHERE corp_id = ?
          AND expires_at IS NOT NULL
          AND expires_at > CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+09:00')
        `,
        [id]
      );
      if (ads[0]?.cnt > 0) {
        return res.status(409).json({
          ok: false,
          code: 'ACTIVE_AD',
          message: '유효기간이 남은 기업 광고가 있어 카드를 숨길 수 없습니다.',
        });
      }
    }


    await updateVisibility({ actorType, id, visible });

    // TODO: 필요시 로깅/이벤트 발행(WebSocket) 추가

    return res.json({ ok: true });
  } catch (e) {
    console.error('[ERROR] POST /self_visibility:', e);
    return res.status(500).json({ ok: false, message: 'server error' });
  }
});

/**
 * 현재 공개/숨김 상태 조회 (유저/기업 공용)
 * GET /matching_user_corp/self_visibility?actorType=user|corp&id=123
 * 응답: { ok:true, hidden:0|1 }
 */
router.get('/self_visibility', async (req, res) => {
  try {
    const actorType = normalizeActor(req.query?.actorType);
    const id = toInt(req.query?.id);
    if (!actorType || id == null) {
      return res.status(400).json({ ok:false, message:"actorType('user'|'corp'), id 필요" });
    }

    const hidden = await fetchHidden({ actorType, id });
    if (hidden == null) return res.status(404).json({ ok:false, message:'not found' });

    return res.json({ ok:true, hidden });
  } catch (e) {
    console.error('[ERROR] GET /self_visibility:', e);
    return res.status(500).json({ ok:false, message:'server error' });
  }
});

module.exports = router;
