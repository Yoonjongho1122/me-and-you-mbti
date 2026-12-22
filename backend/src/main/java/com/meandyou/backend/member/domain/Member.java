package com.meandyou.backend.member.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

@Entity
@Table(name = "members")
public class Member {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private String email;

    @Column(name = "password_hash", nullable = false, length = 100)
    private String passwordHash;

    @Column(nullable = false, length = 20)
    private String nickname;

    @Column(columnDefinition = "CHAR(4)")
    private String mbti;

    /** 프리미엄이 끝나는 시각. null이면 무료. */
    @Column(name = "premium_until")
    private Instant premiumUntil;

    /** 결제 서비스에서 이 회원을 가리키는 ID. 이메일과 회원 번호를 밖으로 내보내지 않으려고 따로 둔다. */
    @Column(name = "app_user_id", nullable = false, updatable = false, unique = true, length = 36)
    private String appUserId;

    /** 구독 상태를 마지막으로 조회한 시각. */
    @Column(name = "premium_synced_at")
    private Instant premiumSyncedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    protected Member() {
    }

    public Member(String email, String passwordHash, String nickname, String mbti) {
        this.email = email;
        this.passwordHash = passwordHash;
        this.nickname = nickname;
        this.mbti = mbti;
        this.appUserId = UUID.randomUUID().toString();
    }

    public void changeMbti(String mbti) {
        this.mbti = mbti;
    }

    public boolean isPremium(Instant now) {
        return premiumUntil != null && premiumUntil.isAfter(now);
    }

    public Long getId() {
        return id;
    }

    public String getEmail() {
        return email;
    }

    public String getPasswordHash() {
        return passwordHash;
    }

    public String getNickname() {
        return nickname;
    }

    public String getMbti() {
        return mbti;
    }

    public Instant getPremiumUntil() {
        return premiumUntil;
    }

    public String getAppUserId() {
        return appUserId;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
