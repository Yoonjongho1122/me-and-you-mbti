package com.meandyou.backend.consult.controller;

import com.meandyou.backend.consult.dto.ConsultRequest;
import com.meandyou.backend.consult.dto.ConsultResponse;
import com.meandyou.backend.consult.service.ConsultService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/relationships/{id}/consultations")
public class ConsultController {

    private final ConsultService consultService;

    public ConsultController(ConsultService consultService) {
        this.consultService = consultService;
    }

    @PostMapping
    public ConsultResponse consult(
            @AuthenticationPrincipal Jwt jwt, @PathVariable Long id, @Valid @RequestBody ConsultRequest req) {
        return consultService.consult(Long.valueOf(jwt.getSubject()), id, req.situation());
    }
}
