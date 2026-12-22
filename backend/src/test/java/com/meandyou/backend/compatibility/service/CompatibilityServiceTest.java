package com.meandyou.backend.compatibility.service;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import org.junit.jupiter.api.Test;

class CompatibilityServiceTest {

    @Test
    void 하루는_한국_시간_자정에_바뀐다() {
        assertThat(CompatibilityService.today(at("2026-12-22T14:59:59Z"))).isEqualTo(LocalDate.of(2026, 12, 22));
        assertThat(CompatibilityService.today(at("2026-12-22T15:00:00Z"))).isEqualTo(LocalDate.of(2026, 12, 23));
    }

    private static Clock at(String instant) {
        return Clock.fixed(Instant.parse(instant), ZoneOffset.UTC);
    }
}
