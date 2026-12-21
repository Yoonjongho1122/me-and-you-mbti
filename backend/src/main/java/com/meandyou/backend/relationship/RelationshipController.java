package com.meandyou.backend.relationship;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.member.Mbti;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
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

    public RelationshipController(RelationshipRepository relationships) {
        this.relationships = relationships;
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

    public record RelationshipResponse(Long id, String nickname, RelationType type, String mbti, Instant createdAt) {
        static RelationshipResponse of(Relationship r) {
            return new RelationshipResponse(r.getId(), r.getNickname(), r.getType(), r.getMbti(), r.getCreatedAt());
        }
    }

    @GetMapping
    @Transactional(readOnly = true)
    public List<RelationshipResponse> list(@AuthenticationPrincipal Jwt jwt) {
        return relationships.findAllByMemberIdOrderByIdAsc(memberId(jwt)).stream()
                .map(RelationshipResponse::of)
                .toList();
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @Transactional
    public RelationshipResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody RelationshipRequest req) {
        Relationship saved = relationships.saveAndFlush(
                new Relationship(memberId(jwt), req.nickname().trim(), req.type(), req.mbti()));
        return RelationshipResponse.of(saved);
    }

    @GetMapping("/{id}")
    @Transactional(readOnly = true)
    public RelationshipResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable Long id) {
        return RelationshipResponse.of(load(jwt, id));
    }

    @PutMapping("/{id}")
    @Transactional
    public RelationshipResponse update(
            @AuthenticationPrincipal Jwt jwt, @PathVariable Long id, @Valid @RequestBody RelationshipRequest req) {
        Relationship r = load(jwt, id);
        r.update(req.nickname().trim(), req.type(), req.mbti());
        return RelationshipResponse.of(r);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @Transactional
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable Long id) {
        relationships.delete(load(jwt, id));
    }

    private Relationship load(Jwt jwt, Long id) {
        return relationships.findByIdAndMemberId(id, memberId(jwt))
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "RELATIONSHIP_NOT_FOUND", "관계를 찾을 수 없어요"));
    }

    private static Long memberId(Jwt jwt) {
        return Long.valueOf(jwt.getSubject());
    }
}
