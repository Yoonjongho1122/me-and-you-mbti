-- 결제 서비스(RevenueCat)에 알려줄 회원 ID. 이메일이나 회원 번호 대신 추측할 수 없는 값을 쓴다.
-- premium_synced_at: 구독 상태를 조회한 시각. 늦게 도착한 옛 조회 결과가 새 결과를 덮지 못하게 한다.
ALTER TABLE members
    ADD COLUMN app_user_id       VARCHAR(36) NULL,
    ADD COLUMN premium_synced_at DATETIME(6) NULL;

UPDATE members SET app_user_id = LOWER(HEX(RANDOM_BYTES(16)));

ALTER TABLE members
    MODIFY COLUMN app_user_id VARCHAR(36) NOT NULL,
    ADD CONSTRAINT uk_members_app_user_id UNIQUE (app_user_id);
