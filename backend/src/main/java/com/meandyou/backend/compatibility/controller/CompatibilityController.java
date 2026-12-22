package com.meandyou.backend.compatibility.controller;

import com.meandyou.backend.compatibility.dto.CompatibilityResult;
import com.meandyou.backend.compatibility.dto.CompatibilityUsage;
import com.meandyou.backend.compatibility.service.CompatibilityService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1")
public class CompatibilityController {

    private final CompatibilityService service;

    public CompatibilityController(CompatibilityService service) {
        this.service = service;
    }

    /** 궁합 열기. 오늘 횟수를 쓸 수 있어서 GET이 아니라 POST다. */
    @PostMapping("/relationships/{id}/compatibility")
    public CompatibilityResult open(@AuthenticationPrincipal Jwt jwt, @PathVariable Long id) {
        return service.open(Long.valueOf(jwt.getSubject()), id);
    }

    /** 오늘 남은 궁합 횟수. */
    @GetMapping("/compatibility/usage")
    public CompatibilityUsage usage(@AuthenticationPrincipal Jwt jwt) {
        return service.usageToday(Long.valueOf(jwt.getSubject()));
    }
}
