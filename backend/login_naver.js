const express = require("express");
const router  = express.Router();
const pool    = require("./db");

/**
 * [POST] /register_naver_user
 * 네이버 로그인 완료 후 회원가입 → id‧name‧mobile 저장
 */
router.post("/register_naver_user", async (req, res) => {
    // 프런트가 snsId 또는 naverId 어떤 키로 보내더라도 허용
    const naverId = req.body.naverId || req.body.snsId || "";
    const { name = "", mobile = "" } = req.body;
  
    console.log("[NAVER] register →", { naverId, name, mobile });   // 확인용 로그
  

  if (!naverId) {
    return res.status(400).json({ message: "naverId 누락" });
  }

  const username = `naver_${naverId}`;          // 고정 prefix

  try {
    /* 중복 체크 */
    const [dup] = await pool.query(
      "SELECT id FROM users WHERE naver_uid = ?",
      [naverId]
    );
    if (dup.length > 0) {
      return res.status(400).json({ message: "이미 가입된 사용자입니다." });
    }

    /* INSERT */
    const [result] = await pool.query(
      `INSERT INTO users
         (username, password, name, phone, naver_uid)
       VALUES (?, '', ?, ?, ?)`,
      [username, name, mobile, naverId]
    );

    console.log("✅ 네이버 회원가입 성공, user ID:", result.insertId);
    return res.status(200).json({ message: "네이버 회원가입 성공", id: result.insertId });
  } catch (err) {
    console.error("❌ 네이버 회원가입 DB 오류:", err);
    return res.status(500).json({ message: "서버 오류가 발생했습니다." });
  }
});


/**
 * [POST] /check_naver_account
 * 네이버 로그인 시 가입 여부 확인
 */
router.post("/check_naver_account", async (req, res) => {
  const naverId = (req.body.naverId || req.body.snsId || "").toString();
  console.log("네이버 UID 확인 요청:", naverId);

  if (!naverId) {
    return res.status(400).json({ isRegistered: false, message: "naverId가 없습니다." });
  }

  try {
    const [rows] = await pool.query(
      `SELECT id, name, phone FROM users WHERE naver_uid = ?`,
      [naverId]
    );

    if (rows.length === 0) {
      return res.json({ isRegistered: false });
    }

    const user = rows[0];
    const userId = user.id;

    // 학력, 경력 확인
    const [eduRows] = await pool.query(
      `SELECT COUNT(*) AS eduCount FROM user_education WHERE user_id = ?`,
      [userId]
    );
    const eduCount = eduRows[0]?.eduCount || 0;

    const [careerRows] = await pool.query(
      `SELECT COUNT(*) AS careerCount FROM user_career WHERE user_id = ?`,
      [userId]
    );
    const careerCount = careerRows[0]?.careerCount || 0;

        return res.json({
            isRegistered: true,
            user: {
              userId,
              name        : user.name,
              phone       : user.phone,
              hasEducation: eduCount  > 0,
              hasCareer   : careerCount > 0,
            },
          });
  } catch (err) {
    console.error("❌ DB 쿼리 오류:", err);
    return res.status(500).json({ isRegistered: false, message: "서버 오류가 발생했습니다." });
  }
});

module.exports = router;
