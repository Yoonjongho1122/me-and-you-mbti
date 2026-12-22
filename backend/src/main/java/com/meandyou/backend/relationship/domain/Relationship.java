package com.meandyou.backend.relationship.domain;

import com.meandyou.backend.common.ApiException;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import org.springframework.http.HttpStatus;

@Entity
@Table(name = "relationships")
public class Relationship {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "member_id", nullable = false, updatable = false)
    private Long memberId;

    @Column(nullable = false, length = 10)
    private String nickname;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private RelationType type;

    @Column(nullable = false, columnDefinition = "CHAR(4)")
    private String mbti;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    protected Relationship() {
    }

    public Relationship(Long memberId, String nickname, RelationType type, String mbti) {
        this.memberId = memberId;
        this.nickname = nickname;
        this.type = type;
        this.mbti = mbti;
    }

    public void update(String nickname, RelationType type, String mbti) {
        this.nickname = nickname;
        this.type = type;
        this.mbti = mbti;
    }

    public static ApiException notFound() {
        return new ApiException(HttpStatus.NOT_FOUND, "RELATIONSHIP_NOT_FOUND", "관계를 찾을 수 없어요");
    }

    public Long getId() {
        return id;
    }

    public Long getMemberId() {
        return memberId;
    }

    public String getNickname() {
        return nickname;
    }

    public RelationType getType() {
        return type;
    }

    public String getMbti() {
        return mbti;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
