package com.meandyou.backend.relationship.repository;

import com.meandyou.backend.relationship.domain.Relationship;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface RelationshipRepository extends JpaRepository<Relationship, Long> {

    List<Relationship> findAllByMemberIdOrderByIdAsc(Long memberId);

    /** 내 관계만 찾는다. 남의 id를 넣으면 비어 있다. */
    Optional<Relationship> findByIdAndMemberId(Long id, Long memberId);
}
