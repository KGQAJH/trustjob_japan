-- uploaded_images 테이블에 type 컬럼 추가
ALTER TABLE `uploaded_images` 
ADD COLUMN `type` ENUM('main', 'sub') DEFAULT 'sub' AFTER `upload_date`;

-- uploaded_images_corp 테이블에 type 컬럼 추가
ALTER TABLE `uploaded_images_corp` 
ADD COLUMN `type` ENUM('main', 'sub') DEFAULT 'sub' AFTER `upload_date`;

-- 기존 데이터 중 첫 번째 이미지를 main으로 설정 (유저)
UPDATE `uploaded_images` u1
SET `type` = 'main'
WHERE u1.id = (
    SELECT u2.id 
    FROM (SELECT * FROM `uploaded_images`) u2 
    WHERE u2.user_id = u1.user_id 
    ORDER BY u2.upload_date ASC 
    LIMIT 1
);

-- 기존 데이터 중 첫 번째 이미지를 main으로 설정 (기업)
UPDATE `uploaded_images_corp` c1
SET `type` = 'main'
WHERE c1.id = (
    SELECT c2.id 
    FROM (SELECT * FROM `uploaded_images_corp`) c2 
    WHERE c2.corp_id = c1.corp_id 
    ORDER BY c2.upload_date ASC 
    LIMIT 1
);

