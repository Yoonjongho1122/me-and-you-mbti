-- 프리미엄이 끝나는 시각. NULL이면 무료. 7주차 결제 연동이 이 값을 채운다.
ALTER TABLE members ADD COLUMN premium_until DATETIME(6) NULL;

-- 궁합을 새로 연 기록. 하루 횟수를 세고, 이미 본 조합인지 확인한다.
-- 관계를 지워도 기록은 남긴다. 지우고 다시 등록해서 횟수를 되돌리지 못하게 하려는 것이다.
CREATE TABLE compat_views (
    id              BIGINT      NOT NULL AUTO_INCREMENT,
    member_id       BIGINT      NOT NULL,
    relationship_id BIGINT      NULL,
    my_mbti         CHAR(4)     NOT NULL,
    other_mbti      CHAR(4)     NOT NULL,
    viewed_on       DATE        NOT NULL,
    created_at      DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uk_compat_views_pair UNIQUE (relationship_id, my_mbti, other_mbti),
    CONSTRAINT fk_compat_views_member FOREIGN KEY (member_id) REFERENCES members (id) ON DELETE CASCADE,
    CONSTRAINT fk_compat_views_relationship FOREIGN KEY (relationship_id) REFERENCES relationships (id) ON DELETE SET NULL
);

CREATE INDEX idx_compat_views_member_day ON compat_views (member_id, viewed_on);
