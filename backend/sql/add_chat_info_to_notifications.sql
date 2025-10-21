-- notifications 테이블에 채팅방 정보 컬럼 추가
ALTER TABLE notifications 
ADD COLUMN chat_room_id INT NULL AFTER job_post_id,
ADD COLUMN chat_user_id INT NULL AFTER chat_room_id,
ADD COLUMN chat_corp_id INT NULL AFTER chat_user_id;

-- 인덱스 추가
CREATE INDEX idx_notifications_chat_room_id ON notifications(chat_room_id);
