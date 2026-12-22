package com.meandyou.backend.relationship.controller;

import com.meandyou.backend.relationship.dto.RelationshipRequest;
import com.meandyou.backend.relationship.dto.RelationshipResponse;
import com.meandyou.backend.relationship.service.RelationshipService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/relationships")
public class RelationshipController {

    private final RelationshipService relationshipService;

    public RelationshipController(RelationshipService relationshipService) {
        this.relationshipService = relationshipService;
    }

    @GetMapping
    public List<RelationshipResponse> list(@AuthenticationPrincipal Jwt jwt) {
        return relationshipService.list(memberId(jwt));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public RelationshipResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody RelationshipRequest req) {
        return relationshipService.create(memberId(jwt), req);
    }

    @GetMapping("/{id}")
    public RelationshipResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable Long id) {
        return relationshipService.get(memberId(jwt), id);
    }

    @PutMapping("/{id}")
    public RelationshipResponse update(
            @AuthenticationPrincipal Jwt jwt, @PathVariable Long id, @Valid @RequestBody RelationshipRequest req) {
        return relationshipService.update(memberId(jwt), id, req);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable Long id) {
        relationshipService.delete(memberId(jwt), id);
    }

    private static Long memberId(Jwt jwt) {
        return Long.valueOf(jwt.getSubject());
    }
}
