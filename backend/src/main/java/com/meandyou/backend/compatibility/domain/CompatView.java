package com.meandyou.backend.compatibility.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import org.hibernate.annotations.CreationTimestamp;

/** 궁합을 새로 연 기록 하나 = 하루 횟수 1회. */
@Entity
@Table(name = "compat_views")
public class CompatView {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "member_id", nullable = false, updatable = false)
    private Long memberId;

    /** 관계를 지우면 DB가 NULL로 바꾼다. */
    @Column(name = "relationship_id", updatable = false)
    private Long relationshipId;

    @Column(name = "my_mbti", nullable = false, updatable = false, columnDefinition = "CHAR(4)")
    private String myMbti;

    @Column(name = "other_mbti", nullable = false, updatable = false, columnDefinition = "CHAR(4)")
    private String otherMbti;

    /** 한국 시간 기준 날짜. */
    @Column(name = "viewed_on", nullable = false, updatable = false)
    private LocalDate viewedOn;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected CompatView() {
    }

    public CompatView(Long memberId, Long relationshipId, String myMbti, String otherMbti, LocalDate viewedOn) {
        this.memberId = memberId;
        this.relationshipId = relationshipId;
        this.myMbti = myMbti;
        this.otherMbti = otherMbti;
        this.viewedOn = viewedOn;
    }

    public Long getRelationshipId() {
        return relationshipId;
    }

    public String getOtherMbti() {
        return otherMbti;
    }
}
