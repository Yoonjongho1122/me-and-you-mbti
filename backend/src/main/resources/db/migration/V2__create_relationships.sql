-- 내가 등록한 상대방. 상대방의 실명 대신 별명만 저장한다.
CREATE TABLE relationships (
    id         BIGINT      NOT NULL AUTO_INCREMENT,
    member_id  BIGINT      NOT NULL,
    nickname   VARCHAR(10) NOT NULL,
    type       VARCHAR(10) NOT NULL,
    mbti       CHAR(4)     NOT NULL,
    created_at DATETIME(6) NOT NULL,
    updated_at DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_relationships_member FOREIGN KEY (member_id) REFERENCES members (id) ON DELETE CASCADE
);

CREATE INDEX idx_relationships_member ON relationships (member_id, id);
