package com.meandyou.backend.relationship.controller;

import com.meandyou.backend.compatibility.domain.Compatibility;
import com.meandyou.backend.compatibility.domain.Tier;
import com.meandyou.backend.compatibility.service.CompatibilityService;
import com.meandyou.backend.member.domain.Mbti;
import com.meandyou.backend.relationship.domain.RelationType;
import com.meandyou.backend.relationship.domain.Relationship;
import com.meandyou.backend.relationship.repository.RelationshipRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * 내가 등록한 관계(상대방)를 관리한다.
 * 남의 관계는 있어도 없는 것처럼 404를 돌려준다(존재 여부를 알려주지 않기 위해).
 */
@RestController
@RequestMapping("/api/v1/relationships")
public class RelationshipController {

    private final RelationshipRepository relationships;
    private final CompatibilityService compatibility;

    public RelationshipController(RelationshipRepository relationships, CompatibilityService compatibility) {
        this.relationships = relationships;
        this.compatibility = compatibility;
    }

    public record RelationshipRequest(
            @NotBlank(message = "별명을 입력해 주세요")
            @Size(max = 10, message = "별명은 10자까지예요")
            String nickname,

            @NotNull(message = "관계 유형을 골라 주세요")
            RelationType type,

            @NotBlank(message = Mbti.MESSAGE)
            @Pattern(regexp = Mbti.PATTERN, message = Mbti.MESSAGE)
            String mbti) {
    }

    public record SeenCompatibility(int score, Tier tier) {
    }

    /** compatibility는 이미 본 궁합일 때만 채운다. 안 봤으면 null이라 앱이 "궁합 보기"를 보여준다. */
    public record RelationshipResponse(
            Long id,
            String nickname,
            RelationType type,
            String mbti,
            SeenCompatibility compatibility,
            Instant createdAt) {
    }

    private List<RelationshipResponse> toResponses(Jwt jwt, List<Relationship> relations) {
        Map<Long, Compatibility> seen = compatibility.seen(memberId(jwt), relations);
        return relations.stream()
                .map(r -> {
                    Compatibility c = seen.get(r.getId());
                    return new RelationshipResponse(
                            r.getId(),
                            r.getNickname(),
                            r.getType(),
                            r.getMbti(),
                            c == null ? null : new SeenCompatibility(c.score(), c.tier()),
                            r.getCreatedAt());
                })
                .toList();
    }

    private RelationshipResponse toResponse(Jwt jwt, Relationship r) {
        return toResponses(jwt, List.of(r)).getFirst();
    }

    @GetMapping
    @Transactional(readOnly = true)
    public List<RelationshipResponse> list(@AuthenticationPrincipal Jwt jwt) {
        return toResponses(jwt, relationships.findAllByMemberIdOrderByIdAsc(memberId(jwt)));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @Transactional
    public RelationshipResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody RelationshipRequest req) {
        Relationship saved = relationships.saveAndFlush(
                new Relationship(memberId(jwt), req.nickname().trim(), req.type(), req.mbti()));
        return toResponse(jwt, saved);
    }

    @GetMapping("/{id}")
    @Transactional(readOnly = true)
    public RelationshipResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable Long id) {
        return toResponse(jwt, load(jwt, id));
    }

    @PutMapping("/{id}")
    @Transactional
    public RelationshipResponse update(
            @AuthenticationPrincipal Jwt jwt, @PathVariable Long id, @Valid @RequestBody RelationshipRequest req) {
        Relationship r = load(jwt, id);
        r.update(req.nickname().trim(), req.type(), req.mbti());
        return toResponse(jwt, r);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @Transactional
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable Long id) {
        relationships.delete(load(jwt, id));
    }

    private Relationship load(Jwt jwt, Long id) {
        return relationships.findByIdAndMemberId(id, memberId(jwt))
                .orElseThrow(Relationship::notFound);
    }

    private static Long memberId(Jwt jwt) {
        return Long.valueOf(jwt.getSubject());
    }
}
