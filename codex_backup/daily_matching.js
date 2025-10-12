// daily_matching_v2.js - 일일 매칭 API (새로운 DB 구조 v2.0)
const express = require("express");
const router = express.Router();
const db = require("./db");

router.use(express.json());

/**
 * 헬퍼 함수: 문자열/배열 → Array
 */
function toStringArray(value) {
  if (typeof value === "string") {
    if (value.trim().startsWith("[")) {
      try {
        const parsed = JSON.parse(value);
        if (Array.isArray(parsed)) {
          return parsed.map((s) => typeof s === "string" ? s.trim().toLowerCase() : s);
        }
      } catch (e) {
        console.error("JSON 파싱 실패:", e);
      }
    }
    return value.split(",").map((s) => s.trim().toLowerCase());
  } else if (Array.isArray(value)) {
    return value.map((item) => typeof item === "string" ? item.trim().toLowerCase() : item);
  }
  return [];
}

/**
 * 경력 개월 수 계산
 */
function calculateCareerMonths(startDate, endDate = null) {
  const start = new Date(startDate);
  const end = endDate ? new Date(endDate) : new Date();
  const diffTime = Math.abs(end - start);
  const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
  return Math.floor(diffDays / 30);
}

// ========================================
// 1. 매칭 조건 등록/수정
// ========================================

/**
 * POST /daily_match_v2/condition - 매칭 조건 등록/수정 (UPSERT)
 */
router.post("/condition", async (req, res) => {
  const { id, type, name, gender, age, region, work_type, career, pay, summary } = req.body;

  if (!id || !type || !name) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    await db.query(
      `INSERT INTO etjob_match_condition
       (id, type, name, gender, age, region, work_type, career, pay, summary)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
       name = VALUES(name),
       gender = VALUES(gender),
       age = VALUES(age),
       region = VALUES(region),
       work_type = VALUES(work_type),
       career = VALUES(career),
       pay = VALUES(pay),
       summary = VALUES(summary),
       updated_at = NOW()`,
      [id, type, name, gender || 'none', age || null, region || null, work_type || null, career || null, pay || null, summary || null]
    );

    res.status(200).json({ message: "매칭 조건이 등록/수정되었습니다." });
  } catch (err) {
    console.error("[ERROR] 매칭 조건 등록/수정 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

/**
 * GET /daily_match_v2/condition - 매칭 조건 조회
 */
router.get("/condition", async (req, res) => {
  const { id, type } = req.query;

  if (!id || !type) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    const [rows] = await db.query(
      "SELECT * FROM etjob_match_condition WHERE id = ? AND type = ?",
      [id, type]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: "매칭 조건이 없습니다." });
    }

    res.status(200).json(rows[0]);
  } catch (err) {
    console.error("[ERROR] 매칭 조건 조회 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

// ========================================
// 2. 매칭 시작
// ========================================

/**
 * POST /daily_match_v2/start/user - 구직자 매칭 시작
 */
router.post("/start/user", async (req, res) => {
  const { userId, selectedJob, address, summary } = req.body;

  if (!userId || !selectedJob) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 1. 진행 중인 매칭이 있는지 확인
    const [existingMatch] = await db.query(
      `SELECT * FROM etjob_match_info
       WHERE id = ? AND type = 'user' AND detail_type != 'cancel'
       ORDER BY match_time DESC LIMIT 1`,
      [userId.toString()]
    );

    if (existingMatch.length > 0) {
      return res.status(409).json({ message: "현재 진행 중인 매칭이 있습니다." });
    }

    // 2. 유저 정보 가져오기
    const [userRows] = await db.query(
      "SELECT id, name, birthdate, gender FROM users WHERE id = ?",
      [userId]
    );

    if (userRows.length === 0) {
      return res.status(404).json({ message: "유저를 찾을 수 없습니다." });
    }

    const userBase = userRows[0];

    // 나이 계산
    let age = 0;
    if (userBase.birthdate) {
      const birthDate = new Date(userBase.birthdate);
      age = new Date().getFullYear() - birthDate.getFullYear();
    }

    // 경력 정보 가져오기
    const [careerRows] = await db.query(
      `SELECT start_date, end_date FROM user_career
       WHERE user_id = ? ORDER BY start_date DESC LIMIT 1`,
      [userId]
    );

    let careerMonths = 0;
    if (careerRows.length > 0) {
      careerMonths = calculateCareerMonths(careerRows[0].start_date, careerRows[0].end_date);
    }

    // 3. 매칭 조건 저장/업데이트
    const genderValue = userBase.gender === 1 ? 'male' : userBase.gender === 2 ? 'female' : 'none';

    await db.query(
      `INSERT INTO etjob_match_condition
       (id, type, name, gender, age, region, work_type, career, summary)
       VALUES (?, 'user', ?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
       name = VALUES(name),
       gender = VALUES(gender),
       age = VALUES(age),
       region = VALUES(region),
       work_type = VALUES(work_type),
       career = VALUES(career),
       summary = VALUES(summary),
       updated_at = NOW()`,
      [userId.toString(), userBase.name, genderValue, age, address, selectedJob, careerMonths, summary || null]
    );

    // 4. 매칭 가능한 기업 찾기
    const [corpConditions] = await db.query(`
      SELECT
        cond.id AS corp_id,
        cond.name AS corpName,
        cond.region AS corpAddress,
        cond.work_type AS corpWorkType,
        cond.pay AS workPay,
        cond.summary AS corpSummary
      FROM etjob_match_condition cond
      LEFT JOIN company c ON c.id = cond.id
      WHERE cond.type = 'corp'
        AND COALESCE(c.profile_hidden, 0) = 0
    `);

    if (corpConditions.length === 0) {
      return res.status(404).json({ message: "매칭 가능한 기업이 없습니다." });
    }

    // 5. 우선순위 매칭 (work_type > region)
    const matchedCorps = corpConditions.map((corp) => {
      let priority = 0;

      const corpWorkTypes = toStringArray(corp.corpWorkType);
      const corpRegions = toStringArray(corp.corpAddress);

      if (corpWorkTypes.includes(selectedJob.toLowerCase())) priority += 100;
      if (address && corpRegions.some(r => address.toLowerCase().includes(r))) priority += 10;

      return { ...corp, priority };
    });

    const sortedCorps = matchedCorps.sort((a, b) => b.priority - a.priority);
    const top3 = sortedCorps.slice(0, 3);
    const selectedCorp = top3[Math.floor(Math.random() * top3.length)];

    // 6. 매칭 정보 저장 (스토어드 프로시저 사용)
    await db.query(
      `CALL sp_insert_match_info(?, 'user', ?, 'corp', 'match', 'start')`,
      [userId.toString(), selectedCorp.corp_id]
    );

    // 7. 기업 이미지 가져오기
    let corpImage = "";
    try {
      const [imageRows] = await db.query(
        `SELECT COALESCE(compressed_s3_key, s3_key) AS img_key
         FROM uploaded_images_corp
         WHERE corp_id = ?
         ORDER BY upload_date ASC LIMIT 1`,
        [selectedCorp.corp_id]
      );
      if (imageRows.length > 0) corpImage = imageRows[0].img_key;
    } catch (err) {
      console.error("기업 이미지 조회 실패:", err);
    }

    // 8. 매칭 결과 반환
    res.status(200).json({
      corpId: selectedCorp.corp_id,
      corpName: selectedCorp.corpName,
      corpImage,
      address: selectedCorp.corpAddress,
      jobTitle: selectedJob,
      pay: selectedCorp.workPay,
      summary: selectedCorp.corpSummary,
    });
  } catch (err) {
    console.error("[ERROR] 구직자 매칭 시작 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

/**
 * POST /daily_match_v2/start/corp - 기업 매칭 시작
 */
router.post("/start/corp", async (req, res) => {
  const { corpId, selectedJob, locations, summary } = req.body;

  if (!corpId || !selectedJob) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 1. 진행 중인 매칭이 있는지 확인
    const [existingMatch] = await db.query(
      `SELECT * FROM etjob_match_info
       WHERE id = ? AND type = 'corp' AND detail_type != 'cancel'
       ORDER BY match_time DESC LIMIT 1`,
      [corpId.toString()]
    );

    if (existingMatch.length > 0) {
      return res.status(409).json({ message: "현재 진행 중인 매칭이 있습니다." });
    }

    // 2. 기업 정보 가져오기
    const [corpRows] = await db.query(
      "SELECT id, business_name, address FROM company WHERE id = ?",
      [corpId]
    );

    if (corpRows.length === 0) {
      return res.status(404).json({ message: "기업을 찾을 수 없습니다." });
    }

    const corpBase = corpRows[0];

    // corp_target에서 pay 가져오기
    const [targetRows] = await db.query(
      "SELECT pay FROM corp_target WHERE corp_id = ?",
      [corpId]
    );
    const pay = targetRows[0]?.pay || null;

    // 3. 매칭 조건 저장/업데이트
    await db.query(
      `INSERT INTO etjob_match_condition
       (id, type, name, region, work_type, pay, summary)
       VALUES (?, 'corp', ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
       name = VALUES(name),
       region = VALUES(region),
       work_type = VALUES(work_type),
       pay = VALUES(pay),
       summary = VALUES(summary),
       updated_at = NOW()`,
      [corpId.toString(), corpBase.business_name, locations || corpBase.address, selectedJob, pay, summary || null]
    );

    // 4. 매칭 가능한 유저 찾기
    const [userConditions] = await db.query(`
      SELECT
        cond.id AS user_id,
        cond.name AS userName,
        cond.gender,
        cond.age,
        cond.region AS userAddress,
        cond.work_type AS userWorkType,
        cond.career,
        cond.summary AS userSummary,
        u.profile_image
      FROM etjob_match_condition cond
      LEFT JOIN users u ON u.id = cond.id
      WHERE cond.type = 'user'
        AND COALESCE(u.profile_hidden, 0) = 0
    `);

    if (userConditions.length === 0) {
      return res.status(404).json({ message: "매칭 가능한 인재가 없습니다." });
    }

    // 5. 우선순위 매칭
    const matchedUsers = userConditions.map((user) => {
      let priority = 0;

      const userWorkTypes = toStringArray(user.userWorkType);
      const userRegions = toStringArray(user.userAddress);
      const corpLocations = toStringArray(locations);

      if (userWorkTypes.includes(selectedJob.toLowerCase())) priority += 100;
      if (corpLocations.some(l => userRegions.includes(l.toLowerCase()))) priority += 10;

      return { ...user, priority };
    });

    const sortedUsers = matchedUsers.sort((a, b) => b.priority - a.priority);
    const top3 = sortedUsers.slice(0, 3);
    const selectedUser = top3[Math.floor(Math.random() * top3.length)];

    // 6. 매칭 정보 저장
    await db.query(
      `CALL sp_insert_match_info(?, 'corp', ?, 'user', 'match', 'start')`,
      [corpId.toString(), selectedUser.user_id]
    );

    // 7. 경력 문자열 생성
    let careerDuration = "신입";
    if (selectedUser.career && selectedUser.career > 0) {
      const years = Math.floor(selectedUser.career / 12);
      const months = selectedUser.career % 12;
      if (years > 0 && months > 0) {
        careerDuration = `${years}년 ${months}개월`;
      } else if (years > 0) {
        careerDuration = `${years}년`;
      } else {
        careerDuration = `${months}개월`;
      }
    }

    // 8. 매칭 결과 반환
    res.status(200).json({
      userId: selectedUser.user_id,
      userName: selectedUser.userName,
      userImage: selectedUser.profile_image,
      gender: selectedUser.gender,
      age: selectedUser.age,
      careerTitle: selectedUser.userWorkType,
      careerDuration,
      hopefulJob: selectedUser.userWorkType,
      address: selectedUser.userAddress,
      summary: selectedUser.userSummary,
    });
  } catch (err) {
    console.error("[ERROR] 기업 매칭 시작 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

// ========================================
// 3. 매칭 응답 (수락/거절)
// ========================================

/**
 * POST /daily_match_v2/respond - 매칭 수락/거절
 */
router.post("/respond", async (req, res) => {
  const { id, type, action } = req.body;

  if (!id || !type || !action) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 현재 매칭 정보 조회
    const [matchRows] = await db.query(
      `SELECT * FROM etjob_match_info
       WHERE id = ? AND type = ? AND detail_type != 'cancel'
       ORDER BY match_time DESC LIMIT 1`,
      [id, type]
    );

    if (matchRows.length === 0) {
      return res.status(404).json({ message: "진행 중인 매칭이 없습니다." });
    }

    const matchInfo = matchRows[0];

    if (action === 'accept') {
      // 수락 처리 - match를 'end'로 변경
      await db.query(
        `UPDATE etjob_match_info
         SET match_type = 'match', detail_type = 'end', match_time = CONVERT_TZ(NOW(), '+00:00', '+09:00')
         WHERE idx = ?`,
        [matchInfo.idx]
      );

      // 상대방도 수락했는지 확인 (양방향 매칭 확인)
      const [oppositeMatch] = await db.query(
        `SELECT * FROM etjob_match_info
         WHERE id = ? AND type = ? AND target_id = ? AND target_type = ? AND detail_type = 'end'
         ORDER BY match_time DESC LIMIT 1`,
        [matchInfo.target_id, matchInfo.target_type, matchInfo.id, matchInfo.type]
      );

      let matchState = 'waiting'; // 상대방 수락 대기

      if (oppositeMatch.length > 0) {
        // 양쪽 모두 수락 - work 단계로 진행
        matchState = 'complete';

        // 양쪽 매칭 정보를 work/start로 변경
        await db.query(
          `UPDATE etjob_match_info
           SET match_type = 'work', detail_type = 'start', match_time = CONVERT_TZ(NOW(), '+00:00', '+09:00')
           WHERE idx IN (?, ?)`,
          [matchInfo.idx, oppositeMatch[0].idx]
        );
      }

      return res.status(200).json({
        message: matchState === 'complete' ? "매칭이 완료되었습니다!" : "매칭을 수락했습니다. 상대방의 수락을 기다립니다.",
        matchState
      });

    } else if (action === 'reject') {
      // 거절 처리 - cancel로 변경
      await db.query(
        `UPDATE etjob_match_info
         SET detail_type = 'cancel', match_time = CONVERT_TZ(NOW(), '+00:00', '+09:00')
         WHERE idx = ?`,
        [matchInfo.idx]
      );

      return res.status(200).json({
        message: "매칭을 거절했습니다.",
        matchState: 'cancel'
      });
    }

    return res.status(400).json({ message: "잘못된 action 값입니다." });
  } catch (err) {
    console.error("[ERROR] 매칭 응답 처리 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

// ========================================
// 4. 상태 변경
// ========================================

/**
 * POST /daily_match_v2/update_status - 매칭 상태 변경
 * match_type: match, work, pay
 * detail_type: start, end, cancel
 */
router.post("/update_status", async (req, res) => {
  const { id, type, match_type, detail_type } = req.body;

  if (!id || !type || !match_type || !detail_type) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 현재 매칭 정보 조회
    const [matchRows] = await db.query(
      `SELECT * FROM etjob_match_info
       WHERE id = ? AND type = ? AND detail_type != 'cancel'
       ORDER BY match_time DESC LIMIT 1`,
      [id, type]
    );

    if (matchRows.length === 0) {
      return res.status(404).json({ message: "진행 중인 매칭이 없습니다." });
    }

    const matchInfo = matchRows[0];

    // 상태 변경
    await db.query(
      `UPDATE etjob_match_info
       SET match_type = ?, detail_type = ?, match_time = CONVERT_TZ(NOW(), '+00:00', '+09:00')
       WHERE idx = ?`,
      [match_type, detail_type, matchInfo.idx]
    );

    // 상대방 매칭 정보도 동일하게 변경
    await db.query(
      `UPDATE etjob_match_info
       SET match_type = ?, detail_type = ?, match_time = CONVERT_TZ(NOW(), '+00:00', '+09:00')
       WHERE id = ? AND type = ? AND target_id = ? AND target_type = ? AND detail_type != 'cancel'`,
      [match_type, detail_type, matchInfo.target_id, matchInfo.target_type, matchInfo.id, matchInfo.type]
    );

    res.status(200).json({
      message: "상태가 변경되었습니다.",
      match_type,
      detail_type
    });
  } catch (err) {
    console.error("[ERROR] 상태 변경 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

// ========================================
// 5. 상태 확인
// ========================================

/**
 * GET /daily_match_v2/check_status - 매칭 상태 확인
 */
router.get("/check_status", async (req, res) => {
  const { id, type } = req.query;

  if (!id || !type) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 진행 중인 매칭 정보 조회 (cancel 제외)
    const [matchRows] = await db.query(
      `SELECT * FROM etjob_match_info
       WHERE id = ? AND type = ? AND detail_type != 'cancel'
       ORDER BY match_time DESC LIMIT 1`,
      [id, type]
    );

    if (matchRows.length === 0) {
      return res.status(200).json({
        isInProgress: false,
        matchState: null,
        working: null,
        pay_state: null,
        matchData: null
      });
    }

    const matchInfo = matchRows[0];

    // match_type에 따른 상태 매핑
    let matchState = 'none';
    let working = 'none';
    let payState = 'none';

    if (matchInfo.match_type === 'match') {
      matchState = matchInfo.detail_type === 'start' ? 'start' : 'complete';
    } else if (matchInfo.match_type === 'work') {
      matchState = 'complete';
      working = matchInfo.detail_type; // start, end, cancel
    } else if (matchInfo.match_type === 'pay') {
      matchState = 'complete';
      working = 'end';
      payState = matchInfo.detail_type === 'end' ? 'complete' : 'none';
    }

    // 상대방 정보 조회
    let matchData = null;

    if (matchState === 'complete' && (working === 'start' || working === 'end')) {
      matchData = { matchId: matchInfo.idx };

      if (type === 'user') {
        // 기업 정보 조회
        const [corpRows] = await db.query(
          "SELECT business_name FROM company WHERE id = ?",
          [matchInfo.target_id]
        );

        const [corpCondition] = await db.query(
          "SELECT work_type, region, pay, summary FROM etjob_match_condition WHERE id = ? AND type = 'corp'",
          [matchInfo.target_id]
        );

        const [imageRows] = await db.query(
          `SELECT COALESCE(compressed_s3_key, s3_key) AS img_key
           FROM uploaded_images_corp WHERE corp_id = ? ORDER BY upload_date ASC LIMIT 1`,
          [matchInfo.target_id]
        );

        matchData.corpId = matchInfo.target_id;
        matchData.corpName = corpRows[0]?.business_name || '기업명';
        matchData.corpImage = imageRows[0]?.img_key || '';
        matchData.jobTitle = corpCondition[0]?.work_type || '';
        matchData.address = corpCondition[0]?.region || '';
        matchData.pay = corpCondition[0]?.pay || '';
        matchData.summary = corpCondition[0]?.summary;

      } else {
        // 유저 정보 조회
        const [userRows] = await db.query(
          "SELECT name, gender, profile_image FROM users WHERE id = ?",
          [matchInfo.target_id]
        );

        const [userCondition] = await db.query(
          "SELECT age, work_type, region, career, summary FROM etjob_match_condition WHERE id = ? AND type = 'user'",
          [matchInfo.target_id]
        );

        // 경력 문자열 생성
        let careerDuration = "신입";
        const career = userCondition[0]?.career || 0;
        if (career > 0) {
          const years = Math.floor(career / 12);
          const months = career % 12;
          if (years > 0 && months > 0) {
            careerDuration = `${years}년 ${months}개월`;
          } else if (years > 0) {
            careerDuration = `${years}년`;
          } else {
            careerDuration = `${months}개월`;
          }
        }

        matchData.userId = matchInfo.target_id;
        matchData.userName = userRows[0]?.name || '구직자';
        matchData.userImage = userRows[0]?.profile_image || '';
        matchData.gender = userRows[0]?.gender || 0;
        matchData.age = userCondition[0]?.age || 0;
        matchData.hopefulJob = userCondition[0]?.work_type || '';
        matchData.address = userCondition[0]?.region || '';
        matchData.careerTitle = userCondition[0]?.work_type || '';
        matchData.careerDuration = careerDuration;
        matchData.summary = userCondition[0]?.summary;
      }
    }

    res.status(200).json({
      isInProgress: true,
      matchState,
      working,
      pay_state: payState,
      matchData
    });
  } catch (err) {
    console.error("[ERROR] 상태 확인 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

/**
 * GET /daily_match_v2/history - 매칭 히스토리 조회
 */
router.get("/history", async (req, res) => {
  const { id, type, limit = 10 } = req.query;

  if (!id || !type) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    const [historyRows] = await db.query(
      `SELECT * FROM etjob_match_history
       WHERE id = ? AND type = ?
       ORDER BY created_at DESC
       LIMIT ?`,
      [id, type, parseInt(limit)]
    );

    res.status(200).json({ history: historyRows });
  } catch (err) {
    console.error("[ERROR] 히스토리 조회 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

/**
 * POST /daily_match_v2/cancel - 매칭 취소
 */
router.post("/cancel", async (req, res) => {
  const { id, type } = req.body;

  if (!id || !type) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 진행 중인 매칭 정보 조회
    const [matchRows] = await db.query(
      `SELECT * FROM etjob_match_info
       WHERE id = ? AND type = ? AND detail_type != 'cancel'
       ORDER BY match_time DESC LIMIT 1`,
      [id, type]
    );

    if (matchRows.length === 0) {
      return res.status(404).json({ message: "취소할 매칭이 없습니다." });
    }

    const matchInfo = matchRows[0];

    // 취소 처리
    await db.query(
      `UPDATE etjob_match_info
       SET detail_type = 'cancel', match_time = CONVERT_TZ(NOW(), '+00:00', '+09:00')
       WHERE idx = ?`,
      [matchInfo.idx]
    );

    res.status(200).json({
      message: "매칭이 취소되었습니다.",
      matchState: 'cancel'
    });
  } catch (err) {
    console.error("[ERROR] 매칭 취소 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

module.exports = router;
