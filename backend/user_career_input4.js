const express = require("express");
const multer = require("multer");
const path = require("path");
const fs = require("fs");
const db = require("./db");
const { v4: uuidv4 } = require("uuid");

const router = express.Router();

const allowedExtensions = ['.hwp', '.docx', '.xlsx', '.pdf', '.xls', '.ppt', '.pptx', '.txt'];

// 파일 업로드 설정
const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        const uploadPath = path.join(__dirname, 'uploads');
        if (!fs.existsSync(uploadPath)) {
            fs.mkdirSync(uploadPath, { recursive: true });
        }
        cb(null, uploadPath);
    },
    filename: async (req, file, cb) => {
        try {
            // 한글 파일명 깨짐 방지 (utf8로 강제 변환)
            const sanitizedFileName = Buffer.from(file.originalname, 'latin1').toString('utf8');

            const ext = path.extname(sanitizedFileName).toLowerCase();
            const fileType = req.body.fileType || 'unknown';
            const userId = req.body.userId || 'unknown';

            const tableName = 'user_files';
            const query = `SELECT COUNT(*) AS count FROM ${tableName} WHERE user_id = ? AND file_type = ?`;
            const [rows] = await db.query(query, [userId, fileType]);
            const fileCount = rows[0].count + 1;

            const uniqueFileName = `${fileType}_files${fileCount}${ext}`;
            cb(null, uniqueFileName);
        } catch (error) {
            console.error('파일명 생성 중 오류 발생:', error);
            cb(error);
        }
    }
});

// 파일 필터
const fileFilter = (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    if (allowedExtensions.includes(ext)) {
        cb(null, true);
    } else {
        cb(new Error('허용되지 않는 파일 형식입니다.'));
    }
};

const upload = multer({
    storage: storage,
    fileFilter: fileFilter,
    limits: {
        fileSize: 10 * 1024 * 1024,
    }
});

// 파일 업로드 라우터
router.post('/uploadFiles', upload.single('file'), async (req, res) => {
    const { userId, fileType } = req.body;
    const file = req.file;

    if (!userId || !file || !fileType) {
        return res.status(400).send({ message: '유저 ID, 파일 또는 파일 유형이 누락되었습니다.' });
    }

    try {
        const allowedTypes = ['tax', 'employment', 'portfolio'];
        const finalFileType = allowedTypes.includes(fileType) ? fileType : 'portfolio';

        const tableName = 'user_files';

        // 한글 파일명 변환 및 DB 저장
        const encodedFileName = Buffer.from(file.originalname, 'latin1').toString('utf8');

        const query = `
            INSERT INTO ${tableName} (user_id, original_name, stored_name, file_path, file_type)
            VALUES (?, ?, ?, ?, ?)
        `;
        const [result] = await db.query(query, [
            userId,
            encodedFileName,
            file.filename,
            file.path,
            finalFileType
        ]);

        res.status(200).send({
            message: '파일 업로드 성공',
            fileId: result.insertId,
            fileName: encodedFileName,
        });
    } catch (error) {
        console.error('DB 저장 중 오류 발생:', error);
        res.status(500).send({ message: '서버 오류 발생', error });
    }
});

module.exports = router;
