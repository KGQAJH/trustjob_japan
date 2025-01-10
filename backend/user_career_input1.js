const express = require("express");
const multer = require("multer");
const path = require("path");
const db = require("./db"); // 데이터베이스 연결 모듈
const router = express.Router();
const fs = require('fs');

// 학력 데이터 저장 엔드포인트
router.post("/saveEducation", async (req, res) => {
    try {
        console.log("[DEBUG] /saveEducation 요청 수신. 요청 데이터:", req.body);

        const { userId, level, state, schoolName, duration } = req.body;

        // 필수 데이터 검증
        if (!userId || !level || !state || !schoolName || !duration) {
            console.error("[ERROR] /saveEducation: 필수 데이터 누락:", { userId, level, state, schoolName, duration });
            return res.status(400).send("필수 데이터가 누락되었습니다.");
        }

        const sql = `
          INSERT INTO user_education (user_id, level, state, school_name, duration)
          VALUES (?, ?, ?, ?, ?)
        `;

        console.log("[DEBUG] /saveEducation: DB 쿼리 준비 완료.");

        // DB 쿼리 실행
        console.log("[DEBUG] /saveEducation: DB 쿼리 실행 시작.");
        const [result] = await db.execute(sql, [userId, level, state, schoolName, duration]);

        console.log("[DEBUG] /saveEducation: 학력 데이터 저장 성공. DB 결과:", result);
        res.status(200).send({ message: "학력 데이터가 저장되었습니다.", id: result.insertId });
    } catch (err) {
        console.error("[ERROR] /saveEducation: DB 저장 중 오류 발생:", err);
        res.status(500).send("DB에 데이터를 저장하지 못했습니다.");
    }
});

// 경력 데이터 저장 엔드포인트
router.post("/career", async (req, res) => {
    try {
        console.log("[DEBUG] /career 요청 수신. 요청 데이터:", req.body);

        const { userId, company, task, duration } = req.body;

        // 필수 데이터 검증
        if (!userId || !company || !task || !duration) {
            console.error("[ERROR] /career: 필수 데이터 누락:", { userId, company, task, duration });
            return res.status(400).send("필수 데이터가 누락되었습니다.");
        }

        const sql = `
          INSERT INTO user_career (user_id, company, task, duration)
          VALUES (?, ?, ?, ?)
        `;

        console.log("[DEBUG] /career: DB 쿼리 준비 완료.");

        // DB 쿼리 실행
        console.log("[DEBUG] /career: DB 쿼리 실행 시작.");
        const [result] = await db.execute(sql, [userId, company, task, duration]);

        console.log("[DEBUG] /career: 경력 데이터 저장 성공. DB 결과:", result);
        res.status(200).send({ message: "경력 데이터가 저장되었습니다.", id: result.insertId });
    } catch (err) {
        console.error("[ERROR] /career: DB 저장 중 오류 발생:", err);
        res.status(500).send("DB에 경력 데이터를 저장하지 못했습니다.");
    }
});


// 이미지 업로드 설정
const storage = multer.diskStorage({
    destination: function (req, file, cb) {
        cb(null, 'uploads/'); // 이미지 저장 폴더
    },
    filename: function (req, file, cb) {
        const uniqueSuffix = Date.now() + path.extname(file.originalname);
        cb(null, uniqueSuffix);
    }
});

const upload = multer({ storage: storage });

// 이미지 업로드 엔드포인트
router.post("/uploadImages", upload.single('image'), async (req, res) => {
    try {
        console.log("[DEBUG] /uploadImages: 이미지 업로드 요청 도착");
        console.log("[DEBUG] uploadImages: 파일 정보:", req.file);

        if (!req.file) {
            console.error("[ERROR] /uploadImages: 파일 업로드 실패");
            return res.status(400).send("이미지가 업로드되지 않았습니다.");
        }

        const { userId } = req.body; // userId 전달이 필요한 경우

        // userId가 필요하다면 클라이언트에서 함께 보내야 합니다
        if (!userId) {
            console.error("[ERROR] /uploadImages: userId 누락");
            return res.status(400).send("userId가 누락되었습니다.");
        }

        const imagePath = req.file.path;

        console.log("[DEBUG] /uploadImages: DB 쿼리 준비 완료.");

        // DB 쿼리 실행
        console.log("[DEBUG] /uploadImages: DB 쿼리 실행 시작.");
        const [result] = await db.execute(
            `INSERT INTO uploaded_images (user_id, original_name, saved_name) VALUES (?, ?, ?)`,
            [userId, req.file.originalname, req.file.filename]
        );

        console.log("[DEBUG] /uploadImages: 이미지 업로드 성공. DB 결과:", result);
        res.status(200).send({ message: "이미지 업로드가 완료되었습니다.", id: result.insertId });
    } catch (err) {
        console.error("[ERROR] /uploadImages: 이미지 업로드 중 오류 발생:", err);
        res.status(500).send("이미지 업로드 중 오류가 발생했습니다.");
    }
});

module.exports = router;
