const express = require("express");
const multer = require("multer");
const path = require("path");
const db = require("./db"); // 데이터베이스 연결 모듈
const router = express.Router();
const fs = require('fs');

// 학력 데이터 저장 엔드포인트
router.post("/saveEducation", (req, res) => {
    console.log("요청 데이터:", req.body); // 요청 데이터를 로그로 출력
  
    const { userId, level, state, schoolName, duration } = req.body;
  
    if (!userId || !level || !state || !schoolName || !duration) {
      console.error("필수 데이터가 누락되었습니다.");
      return res.status(400).send("필수 데이터가 누락되었습니다.");
    }
  
    const sql = `
      INSERT INTO user_education (user_id, level, state, school_name, duration)
      VALUES (?, ?, ?, ?, ?)
    `;
    db.query(sql, [userId, level, state, schoolName, duration], (err, result) => {
      if (err) {
        console.error("DB 저장 중 오류 발생:", err);
        return res.status(500).send("DB에 데이터를 저장하지 못했습니다.");
      }
      console.log("DB 저장 성공:", result);
      res.send({ message: "학력 데이터가 저장되었습니다.", id: result.insertId });
    });
});

router.post("/career", (req, res) => {
    const { userId, company, task, duration } = req.body;
  
    if (!userId || !company || !task || !duration) {
      return res.status(400).send("필수 데이터가 누락되었습니다.");
    }
  
    const countSql = `
      SELECT COUNT(*) AS careerCount
      FROM user_career
      WHERE user_id = ?
    `;
  
    db.query(countSql, [userId], (err, result) => {
      if (err) {
        console.error("경력 개수 조회 중 오류 발생:", err);
        return res.status(500).send("DB 오류 발생");
      }
  
      const careerCount = result[0].careerCount;
      if (careerCount >= 3) {
        return res.status(400).send("경력은 최대 3개까지만 추가할 수 있습니다.");
      }
  
      const insertSql = `
        INSERT INTO user_career (user_id, company, task, duration)
        VALUES (?, ?, ?, ?)
      `;
  
      db.query(insertSql, [userId, company, task, duration], (err, result) => {
        if (err) {
          console.error("경력 데이터 저장 중 오류 발생:", err);
          return res.status(500).send("DB에 경력 데이터를 저장하지 못했습니다.");
        }
        res.send({ message: "경력 데이터가 저장되었습니다.", id: result.insertId });
      });
    });
});

// 이미지 업로드 설정 및 API
const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        const uploadPath = path.join(__dirname, "uploads");
        // 디렉터리가 없으면 생성
        if (!fs.existsSync(uploadPath)) {
            fs.mkdirSync(uploadPath, { recursive: true });
            console.log(`업로드 디렉터리가 생성되었습니다: ${uploadPath}`);
        }
        cb(null, uploadPath);
    },
    filename: (req, file, cb) => {
        const uniqueSuffix = Date.now() + path.extname(file.originalname);
        cb(null, uniqueSuffix);
    },
});

const upload = multer({
    storage,
    limits: { fileSize: 5 * 1024 * 1024 }, // 최대 5MB 파일 크기 제한
    fileFilter: (req, file, cb) => {
        console.log("파일 정보:", {
            originalname: file.originalname,
            mimetype: file.mimetype,
        }); // MIME 타입 출력

        // MIME 타입 강제 변환
        let mimeType = file.mimetype;
        if (mimeType === "application/octet-stream") {
            const ext = path.extname(file.originalname).toLowerCase();
            if (ext === ".png") mimeType = "image/png";
            if (ext === ".jpg" || ext === ".jpeg") mimeType = "image/jpeg";
            if (ext === ".gif") mimeType = "image/gif";
        }

        const allowedTypes = ["image/jpeg", "image/png", "image/gif"];
        if (!allowedTypes.includes(mimeType)) {
            console.error("허용되지 않는 파일 형식:", mimeType);
            return cb(
                new Error(
                    `허용되지 않는 파일 형식입니다: ${mimeType}. JPEG, PNG, GIF 파일만 업로드 가능합니다.`
                )
            );
        }
        cb(null, true);
    },
});

router.post("/uploadImages", upload.single("image"), (req, res) => {
    console.log("이미지 업로드 요청 도착"); // 요청 로그
    if (!req.file) {
        console.error("파일 업로드 실패: 파일이 전송되지 않았습니다.");
        return res.status(400).send("이미지가 업로드되지 않았습니다.");
    }

    const { originalname, filename } = req.file;
    console.log("이미지 파일 업로드 성공:", { originalname, filename });

    // DB에 이미지 정보 저장
    const sql = `INSERT INTO uploaded_images (original_name, saved_name) VALUES (?, ?)`;
    db.query(sql, [originalname, filename], (err) => {
        if (err) {
            console.error("DB 저장 중 오류 발생:", err);
            return res.status(500).send("DB에 이미지를 저장하지 못했습니다.");
        }
        console.log("DB 저장 성공:", { originalname, saved_name: filename });
        res.status(200).send({ message: "이미지가 성공적으로 업로드되었습니다." });
    });
});


// 이미지 반환 엔드포인트
router.get("/images/:filename", (req, res) => {
    const filename = req.params.filename;
    const filePath = path.join(__dirname, "uploads", filename);

    // 파일 존재 여부 확인
    res.sendFile(filePath, (err) => {
        if (err) {
            console.error("이미지 반환 중 오류 발생:", err);
            res.status(404).send("이미지를 찾을 수 없습니다.");
        }
    });
});


module.exports = router;
