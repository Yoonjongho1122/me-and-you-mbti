package com.meandyou.backend.relationship.service;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.compatibility.domain.Compatibility;
import com.meandyou.backend.compatibility.service.CompatibilityService;
import com.meandyou.backend.member.repository.MemberRepository;
import com.meandyou.backend.relationship.domain.Relationship;
import com.meandyou.backend.relationship.dto.RelationshipRequest;
import com.meandyou.backend.relationship.dto.RelationshipResponse;
import com.meandyou.backend.relationship.repository.RelationshipRepository;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 내가 등록한 관계(상대방)를 관리한다.
 * 남의 관계는 있어도 없는 것처럼 404를 돌려준다(존재 여부를 알려주지 않기 위해).
 */
@Service
public class RelationshipService {

    private final RelationshipRepository relationships;
    private final MemberRepository members;
    private final CompatibilityService compatibilityService;

    public RelationshipService(
            RelationshipRepository relationships, MemberRepository members, CompatibilityService compatibilityService) {
        this.relationships = relationships;
        this.members = members;
        this.compatibilityService = compatibilityService;
    }

    @Transactional(readOnly = true)
    public List<RelationshipResponse> list(Long memberId) {
        return toResponses(memberId, relationships.findAllByMemberIdOrderByIdAsc(memberId));
    }

    @Transactional(readOnly = true)
    public RelationshipResponse get(Long memberId, Long id) {
        return toResponse(memberId, load(memberId, id));
    }

    @Transactional
    public RelationshipResponse create(Long memberId, RelationshipRequest req) {
        // 탈퇴한 뒤에도 다른 기기의 액세스 토큰은 잠시 살아 있다.
        if (!members.existsById(memberId)) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "MEMBER_NOT_FOUND", "다시 로그인해 주세요");
        }
        Relationship saved = relationships.saveAndFlush(
                new Relationship(memberId, req.nickname().trim(), req.type(), req.mbti()));
        return toResponse(memberId, saved);
    }

    @Transactional
    public RelationshipResponse update(Long memberId, Long id, RelationshipRequest req) {
        Relationship r = load(memberId, id);
        r.update(req.nickname().trim(), req.type(), req.mbti());
        return toResponse(memberId, r);
    }

    @Transactional
    public void delete(Long memberId, Long id) {
        relationships.delete(load(memberId, id));
    }

    private Relationship load(Long memberId, Long id) {
        return relationships.findByIdAndMemberId(id, memberId).orElseThrow(Relationship::notFound);
    }

    private List<RelationshipResponse> toResponses(Long memberId, List<Relationship> relations) {
        Map<Long, Compatibility> seen = compatibilityService.seen(memberId, relations);
        return relations.stream().map(r -> RelationshipResponse.of(r, seen.get(r.getId()))).toList();
    }

    private RelationshipResponse toResponse(Long memberId, Relationship r) {
        return toResponses(memberId, List.of(r)).getFirst();
    }
}
