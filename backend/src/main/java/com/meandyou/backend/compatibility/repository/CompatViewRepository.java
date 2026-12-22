package com.meandyou.backend.compatibility.repository;

import com.meandyou.backend.compatibility.domain.CompatView;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CompatViewRepository extends JpaRepository<CompatView, Long> {

    int countByMemberIdAndViewedOn(Long memberId, LocalDate viewedOn);

    boolean existsByRelationshipIdAndMyMbtiAndOtherMbti(Long relationshipId, String myMbti, String otherMbti);

    List<CompatView> findAllByMemberIdAndMyMbtiAndRelationshipIdIsNotNull(Long memberId, String myMbti);
}
