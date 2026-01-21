// corp_proof_verify.js - 기존 업체의 사업자등록증 인증 API
const express = require("express");
const pool = require("./db");
const router = express.Router();

// POST /corp_proof_verify/verify - 사업자등록증 인증 결과 업데이트
router.post("/verify", async (req, res) => {
  try {
    console.log('📋 [corp_proof_verify] /verify 요청 수신');
    console.log('📋 [corp_proof_verify] req.body:', JSON.stringify(req.body));

    const {
      corpId,
      proofOk,        // 인증 결과 (0, 2, 3)
      proofFileUrl,   // 사업자등록증 파일 URL
      ocrName,        // OCR 결과 - 상호명
      ocrOwner,       // OCR 결과 - 대표자
      ocrBizNo        // OCR 결과 - 사업자번호
    } = req.body;

    console.log('📋 [corp_proof_verify] corpId:', corpId, 'type:', typeof corpId);
    console.log('📋 [corp_proof_verify] proofOk:', proofOk, 'type:', typeof proofOk);

    if (!corpId) {
      console.log('📋 [corp_proof_verify] ❌ corpId 누락');
      return res.status(400).json({
        success: false,
        message: "corpId가 필요합니다."
      });
    }

    if (proofOk === undefined || proofOk === null) {
      return res.status(400).json({
        success: false,
        message: "proofOk 값이 필요합니다."
      });
    }

    // 유효한 proofOk 값인지 확인 (0, 2, 3)
    if (![0, 2, 3].includes(proofOk)) {
      return res.status(400).json({
        success: false,
        message: "proofOk 값은 0, 2, 3 중 하나여야 합니다."
      });
    }

    // company 테이블의 proof_ok 값 업데이트
    const updateQuery = `
      UPDATE company
      SET proof_ok = ?,
          proof_file = ?
      WHERE id = ?
    `;

    console.log('📋 [corp_proof_verify] SQL 실행: proofOk=', proofOk, ', proofFileUrl=', proofFileUrl, ', corpId=', corpId);

    const [result] = await pool.query(updateQuery, [proofOk, proofFileUrl || null, corpId]);

    console.log('📋 [corp_proof_verify] SQL 결과: affectedRows=', result.affectedRows, ', changedRows=', result.changedRows);

    if (result.affectedRows === 0) {
      console.log('📋 [corp_proof_verify] ❌ 업데이트할 업체 없음 (affectedRows=0)');
      return res.status(404).json({
        success: false,
        message: "해당 업체를 찾을 수 없습니다."
      });
    }

    console.log(`✅ [corp_proof_verify] corpId=${corpId} proof_ok 업데이트 완료: ${proofOk}`);

    return res.json({
      success: true,
      message: "사업자등록증 인증 완료",
      proofOk: proofOk
    });

  } catch (err) {
    console.error("❌ [corp_proof_verify] 오류:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류가 발생했습니다."
    });
  }
});

// GET /corp_proof_verify/:corpId - 기업 정보 조회 (인증용)
router.get("/:corpId", async (req, res) => {
  try {
    const corpId = Number(req.params.corpId);

    if (!corpId) {
      return res.status(400).json({
        success: false,
        message: "유효한 corpId가 필요합니다."
      });
    }

    const query = `
      SELECT id, business_name, representative_name, business_number, proof_ok, proof_file
      FROM company
      WHERE id = ?
    `;

    const [rows] = await pool.query(query, [corpId]);

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: "해당 업체를 찾을 수 없습니다."
      });
    }

    const company = rows[0];

    return res.json({
      success: true,
      data: {
        corpId: company.id,
        businessName: company.business_name,
        representativeName: company.representative_name,
        businessNumber: company.business_number,
        proofOk: company.proof_ok || 0,
        proofFile: company.proof_file
      }
    });

  } catch (err) {
    console.error("❌ [corp_proof_verify] 조회 오류:", err);
    return res.status(500).json({
      success: false,
      message: "서버 오류가 발생했습니다."
    });
  }
});

module.exports = router;
