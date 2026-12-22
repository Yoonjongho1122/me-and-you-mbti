package com.meandyou.backend.consult.dto;

import java.util.List;

/**
 * @param summary 상황 정리
 * @param otherSide 상대 입장에서 보면
 * @param action 추천 행동
 * @param replies 바로 보낼 답장 3개
 */
public record ConsultResponse(String summary, String otherSide, String action, List<String> replies) {
}
