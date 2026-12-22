package com.meandyou.backend.compatibility.dto;

import com.meandyou.backend.compatibility.domain.Compatibility;

public record CompatibilityResult(
        String myMbti, String otherMbti, Compatibility compatibility, CompatibilityUsage usage) {
}
