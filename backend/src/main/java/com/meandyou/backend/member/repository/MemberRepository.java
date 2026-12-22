package com.meandyou.backend.member.repository;

import com.meandyou.backend.member.domain.Member;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.transaction.annotation.Transactional;

public interface MemberRepository extends JpaRepository<Member, Long> {

    Optional<Member> findByEmail(String email);

    boolean existsByEmail(String email);

    /** 같은 회원의 요청을 한 줄로 세운다. 횟수를 세고 차감할 때 쓴다. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select m from Member m where m.id = :id")
    Optional<Member> findByIdForUpdate(Long id);

    List<Member> findAllByAppUserIdIn(Collection<String> appUserIds);

    /** 이미 더 최근 조회 결과가 저장돼 있으면 바꾸지 않는다. */
    @Transactional
    @Modifying
    @Query("""
            update Member m set m.premiumUntil = :until, m.premiumSyncedAt = :asOf
            where m.id = :id and (m.premiumSyncedAt is null or m.premiumSyncedAt <= :asOf)
            """)
    void updatePremium(Long id, Instant until, Instant asOf);
}
