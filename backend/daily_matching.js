// daily_matching.js - 일일 단일 매칭 API (etjob_match_condition 사용)
const express = require("express");
const router = express.Router();
const db = require("./db");

router.use(express.json());

/**
 * 헬퍼 함수: 문자열/배열 → List<String>
 */
function toStringArray(value) {
  if (typeof value === "string") {
    if (value.trim().startsWith("[") && value.trim().endsWith("]")) {
      try {
        const parsed = JSON.parse(value);
        if (Array.isArray(parsed)) {
          return parsed.map((s) =>
            typeof s === "string" ? s.trim().toLowerCase() : s
          );
        }
      } catch (e) {
        console.error("JSON 파싱 실패:", e);
      }
    }
    return value.split(",").map((s) => s.trim().toLowerCase());
  } else if (Array.isArray(value)) {
    return value.map((item) =>
      typeof item === "string" ? item.trim().toLowerCase() : item
    );
  } else {
    return [];
  }
}

/**
 * 매칭 점수 계산 (간소화 버전)
 */
function computeMatchScore(user, corp) {
  let score = 50; // 기본 점수

  // 직무 매칭
  const userJobs = toStringArray(user.userJobs);
  const corpJobs = toStringArray(corp.corpJobs);
  if (userJobs.some((j) => corpJobs.includes(j))) {
    score += 20;
  }

  // 위치 매칭
  const userLocs = toStringArray(user.userLocations);
  const corpLocs = toStringArray(corp.corpLocations);
  if (userLocs.some((l) => corpLocs.includes(l))) {
    score += 15;
  }

  // 근무 형태 매칭
  const userWorkTypes = toStringArray(user.userWorkTypes);
  const corpWorkTypes = toStringArray(corp.corpWorkTypes);
  if (userWorkTypes.some((w) => corpWorkTypes.includes(w))) {
    score += 10;
  }

  // MBTI 매칭
  if (user.userMbti && corp.corpMbti) {
    if (user.userMbti.toUpperCase() === corp.corpMbti.toUpperCase()) {
      score += 10;
    }
  }

  return Math.min(score, 100); // 최대 100점
}

/**
 * POST /daily_match/user - 구직자 매칭
 */
router.post("/user", async (req, res) => {
  const { userId, selectedJob, address, summary } = req.body;

  if (!userId || !selectedJob) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 1. 현재 working 상태인 매칭이 있는지 확인
    const [existing] = await db.query(
      "SELECT * FROM etjob_match_condition WHERE userid = ? AND type = 'user' AND working = 'start'",
      [userId.toString()]
    );

    if (existing.length > 0) {
      return res
        .status(409)
        .json({ message: "현재 진행 중인 근무가 있어 매칭을 진행할 수 없습니다." });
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
      try {
        const birthDate = new Date(userBase.birthdate);
        age = new Date().getFullYear() - birthDate.getFullYear();
      } catch (e) {
        age = 0;
      }
    }

    // job_preferences
    const [prefRows] = await db.query(
      "SELECT jobs, locations, work_types FROM job_preferences WHERE user_id = ?",
      [userId]
    );
    const userPref = prefRows[0] || {};

    // user_keywords
    const [keywordRows] = await db.query(
      "SELECT mbti FROM user_keywords WHERE user_id = ?",
      [userId]
    );
    const userKeywords = keywordRows[0] || {};

    const userData = {
      id: userBase.id,
      gender: userBase.gender,
      userMbti: userKeywords.mbti || null,
      userJobs: userPref.jobs || null,
      userLocations: userPref.locations || address,
      userWorkTypes: userPref.work_types || null,
    };

    // 3. 모든 기업 조회
    const [corpRows] = await db.query(`
      SELECT
        ct.corp_id,
        cm.business_name AS corpName,
        cm.address AS corpAddress,
        ct.jobs AS corpJobs,
        ct.locations AS corpLocations,
        ct.work_types AS corpWorkTypes,
        ct.pay AS workPay,
        ck.mbti AS corpMbti
      FROM corp_target ct
      LEFT JOIN company cm ON cm.id = ct.corp_id
      LEFT JOIN corp_keywords ck ON ck.corp_id = ct.corp_id
      WHERE COALESCE(cm.profile_hidden, 0) = 0
    `);

    // 4. 매칭 점수 계산
    const matchedCorps = corpRows.map((corp) => ({
      ...corp,
      matchScore: computeMatchScore(userData, corp),
    }));

    // 5. 상위 3개 중 랜덤 선택
    const top3 = matchedCorps
      .sort((a, b) => b.matchScore - a.matchScore)
      .slice(0, 3);

    if (top3.length === 0) {
      return res.status(404).json({ message: "매칭 가능한 기업이 없습니다." });
    }

    const selectedCorp = top3[Math.floor(Math.random() * top3.length)];

    // 6. etjob_match_condition 테이블에 저장
    const genderValue = userBase.gender === 1 ? 'male' : userBase.gender === 2 ? 'female' : 'none';

    const insertResult = await db.query(
      `INSERT INTO etjob_match_condition
       (type, userid, corpid, name, gender, age, region, work_type, pay, summary, match_state, match_time, working)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), ?)`,
      [
        'user',
        userId.toString(),
        selectedCorp.corp_id.toString(),
        userBase.name,
        genderValue,
        age,
        address || userPref.locations || '',
        userPref.work_types || '',
        selectedCorp.workPay || '',
        summary || null, // 사용자가 입력한 summary
        'complete',
        'none' // working 상태를 'none'으로 명시
      ]
    );

    const matchId = insertResult[0].insertId;

    // 7. 기업 이미지 가져오기
    let corpImage = "";
    try {
      const [imageRows] = await db.query(
        `SELECT COALESCE(compressed_s3_key, s3_key) AS img_key
         FROM uploaded_images_corp
         WHERE corp_id = ?
         ORDER BY upload_date ASC
         LIMIT 1`,
        [selectedCorp.corp_id]
      );

      if (imageRows.length > 0 && imageRows[0].img_key) {
        corpImage = imageRows[0].img_key;
        // S3 Presigned URL 생성 로직이 있다면 여기서 호출
      }
    } catch (err) {
      console.error("기업 이미지 조회 실패:", err);
    }

    // 8. 방금 저장한 매칭 조건에서 summary 가져오기
    let matchSummary = summary || null;

    // 9. 매칭 결과 반환
    res.status(200).json({
      matchId,
      corpId: selectedCorp.corp_id,
      corpName: selectedCorp.corpName,
      corpImage,
      address: selectedCorp.corpAddress,
      matchScore: selectedCorp.matchScore,
      jobTitle: selectedJob,
      pay: selectedCorp.workPay,
      summary: matchSummary,
    });
  } catch (err) {
    console.error("[ERROR] 구직자 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

/**
 * POST /daily_match/corp - 기업 매칭
 */
router.post("/corp", async (req, res) => {
  const { corpId, selectedJob, locations, summary } = req.body;

  if (!corpId || !selectedJob) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // 1. 현재 working 상태인 매칭이 있는지 확인
    const [existing] = await db.query(
      "SELECT * FROM etjob_match_condition WHERE corpid = ? AND type = 'corp' AND working = 'start'",
      [corpId.toString()]
    );

    if (existing.length > 0) {
      return res
        .status(409)
        .json({ message: "현재 진행 중인 근무가 있어 매칭을 진행할 수 없습니다." });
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

    // corp_target
    const [targetRows] = await db.query(
      "SELECT jobs, locations, work_types, pay FROM corp_target WHERE corp_id = ?",
      [corpId]
    );
    const corpTarget = targetRows[0] || {};

    // corp_keywords
    const [keywordRows] = await db.query(
      "SELECT mbti FROM corp_keywords WHERE corp_id = ?",
      [corpId]
    );
    const corpKeywords = keywordRows[0] || {};

    const corpData = {
      corpId,
      corpJobs: corpTarget.jobs || selectedJob,
      corpLocations: corpTarget.locations || locations,
      corpWorkTypes: corpTarget.work_types || null,
      corpMbti: corpKeywords.mbti || null,
    };

    // 3. 모든 유저 조회
    const [userRows] = await db.query(`
      SELECT
        u.id,
        u.name,
        u.gender,
        u.birthdate,
        u.profile_image,
        jp.jobs AS userJobs,
        jp.locations AS userLocations,
        jp.work_types AS userWorkTypes,
        uk.mbti AS userMbti
      FROM users u
      LEFT JOIN job_preferences jp ON jp.user_id = u.id
      LEFT JOIN user_keywords uk ON uk.user_id = u.id
      WHERE COALESCE(u.profile_hidden, 0) = 0
    `);

    // 4. 매칭 점수 계산
    const matchedUsers = userRows.map((user) => {
      const matchScore = computeMatchScore(user, corpData);

      // 나이 계산
      let age = 0;
      if (user.birthdate) {
        try {
          const birthDate = new Date(user.birthdate);
          age = new Date().getFullYear() - birthDate.getFullYear();
        } catch (e) {
          age = 0;
        }
      }

      return {
        ...user,
        age,
        matchScore,
      };
    });

    // 5. 상위 3개 중 랜덤 선택
    const top3 = matchedUsers
      .sort((a, b) => b.matchScore - a.matchScore)
      .slice(0, 3);

    if (top3.length === 0) {
      return res.status(404).json({ message: "매칭 가능한 인재가 없습니다." });
    }

    const selectedUser = top3[Math.floor(Math.random() * top3.length)];

    // 6. 경력 정보 가져오기
    let careerTitle = "신입";
    let careerDuration = "";
    try {
      const [careerRows] = await db.query(
        `SELECT job_title, start_date, end_date
         FROM user_career
         WHERE user_id = ?
         ORDER BY start_date DESC
         LIMIT 1`,
        [selectedUser.id]
      );

      if (careerRows.length > 0) {
        const career = careerRows[0];
        careerTitle = career.job_title || "경력";

        // 경력 기간 계산
        const startDate = new Date(career.start_date);
        const endDate = career.end_date
          ? new Date(career.end_date)
          : new Date();
        const diffTime = Math.abs(endDate - startDate);
        const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
        const years = Math.floor(diffDays / 365);
        const months = Math.floor((diffDays % 365) / 30);

        if (years > 0 && months > 0) {
          careerDuration = `${years}년 ${months}개월`;
        } else if (years > 0) {
          careerDuration = `${years}년`;
        } else if (months > 0) {
          careerDuration = `${months}개월`;
        } else {
          careerDuration = "1개월 미만";
        }
      }
    } catch (err) {
      console.error("경력 정보 조회 실패:", err);
    }

    // 7. etjob_match_condition 테이블에 저장
    const genderValue = selectedUser.gender === 1 ? 'male' : selectedUser.gender === 2 ? 'female' : 'none';

    const insertResult = await db.query(
      `INSERT INTO etjob_match_condition
       (type, userid, corpid, name, gender, age, region, work_type, pay, summary, match_state, match_time, working)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), ?)`,
      [
        'corp',
        selectedUser.id.toString(),
        corpId.toString(),
        corpBase.business_name,
        genderValue,
        selectedUser.age,
        corpBase.address || '',
        corpTarget.work_types || '',
        corpTarget.pay || '',
        summary || null, // 기업이 입력한 summary
        'complete',
        'none' // working 상태를 'none'으로 명시
      ]
    );

    const matchId = insertResult[0].insertId;

    // 8. 주소 정보 가져오기
    let userAddress = "";
    try {
      const [prefRows] = await db.query(
        "SELECT locations FROM job_preferences WHERE user_id = ?",
        [selectedUser.id]
      );
      if (prefRows.length > 0) {
        userAddress = prefRows[0].locations || "";
      }
    } catch (err) {
      console.error("주소 정보 조회 실패:", err);
    }

    // 9. 방금 저장한 매칭 조건에서 summary 가져오기
    let matchSummary = summary || null;

    // 10. 매칭 결과 반환
    res.status(200).json({
      matchId,
      userId: selectedUser.id,
      userName: selectedUser.name,
      userImage: selectedUser.profile_image,
      gender: selectedUser.gender,
      age: selectedUser.age,
      careerTitle,
      careerDuration,
      hopefulJob: selectedJob,
      address: userAddress,
      matchScore: selectedUser.matchScore,
      summary: matchSummary,
      corpJobTitle: selectedJob, // 경력 비교용
    });
  } catch (err) {
    console.error("[ERROR] 기업 매칭 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

/**
 * POST /daily_match/respond - 매칭 수락/거절 처리
 */
router.post("/respond", async (req, res) => {
  const { matchId, userType, action } = req.body;

  if (!matchId || !userType || !action) {
    return res.status(400).json({ message: "필수 정보가 누락되었습니다." });
  }

  try {
    // matchId로 매칭 정보 조회
    const [matchRows] = await db.query(
      "SELECT * FROM etjob_match_condition WHERE id = ?",
      [matchId]
    );

    if (matchRows.length === 0) {
      return res.status(404).json({ message: "매칭 정보를 찾을 수 없습니다." });
    }

    const matchInfo = matchRows[0];

    // action에 따라 처리
    if (action === 'accept') {
      // 수락 처리
      let newMatchState = matchInfo.match_state;

      if (userType === 'user') {
        // 유저가 수락
        if (matchInfo.match_state === 'corp_accept') {
          // 기업이 이미 수락한 상태 -> complete로 변경
          newMatchState = 'complete';
        } else {
          // 유저만 수락 -> user_accept로 변경
          newMatchState = 'user_accept';
        }
      } else if (userType === 'corp') {
        // 기업이 수락
        if (matchInfo.match_state === 'user_accept') {
          // 유저가 이미 수락한 상태 -> complete로 변경
          newMatchState = 'complete';
        } else {
          // 기업만 수락 -> corp_accept로 변경
          newMatchState = 'corp_accept';
        }
      }

      // match_state 업데이트
      await db.query(
        "UPDATE etjob_match_condition SET match_state = ? WHERE id = ?",
        [newMatchState, matchId]
      );

      // 히스토리에 기록
      await db.query(
        `INSERT INTO etjob_match_history (match_id, userid, corpid, state, action_time)
         VALUES (?, ?, ?, ?, NOW())`,
        [matchId, matchInfo.userid, matchInfo.corpid, 'accept']
      );

      return res.status(200).json({
        message: newMatchState === 'complete' ? "매칭이 완료되었습니다!" : "매칭을 수락했습니다. 상대방의 수락을 기다립니다.",
        matchState: newMatchState
      });

    } else if (action === 'reject') {
      // 거절 처리
      await db.query(
        "UPDATE etjob_match_condition SET match_state = 'reject' WHERE id = ?",
        [matchId]
      );

      // 히스토리에 기록
      await db.query(
        `INSERT INTO etjob_match_history (match_id, userid, corpid, state, action_time)
         VALUES (?, ?, ?, ?, NOW())`,
        [matchId, matchInfo.userid, matchInfo.corpid, 'refuse']
      );

      return res.status(200).json({
        message: "매칭을 거절했습니다.",
        matchState: 'reject'
      });

    } else {
      return res.status(400).json({ message: "잘못된 action 값입니다." });
    }
  } catch (err) {
    console.error("[ERROR] 매칭 응답 처리 실패:", err);
    res.status(500).json({ message: "서버 오류", error: err.message });
  }
});

module.exports = router;
