---
name: gs-regression-suite
description: "고친 버그와 명세의 고정 시험(I01~I27, P1~P8, S1~S12)이 자동 시험으로 덮였는지 대조하고 빠진 것을 보고한다."
argument-hint: "[audit | report]"
allowed-tools: Read, Glob, Grep, Write
---

> 출처: Claude Code Game Studios v1.3.0(abc0de79) `.claude/skills/regression-suite` 를 참고해 이 프로젝트용으로 축약·재작성. MIT — `.claude/THIRD_PARTY_NOTICES.md`. python·yaml-helper·훅·production/ 의존 없음.

# gs-regression-suite

## 기준 목록
- 명세 고정 시험: `docs/part1/POC_CORE_SPEC.md` §1.8(I01~I27), §2.8(P1~P8), §4.4(S1~S12).
- 고친 버그: `docs/part1/bugs/BUG-*.md` 중 상태 CLOSED.

## audit
1. 각 ID가 `game/tests/` 안 시험 함수 이름이나 주석(`# spec: I03`)에 나타나는지 grep.
2. 해당 마일스톤 완료 기준(`PART_1_POC_PLAN.md` §M표)에 든 ID 중 빠진 것 = **차단**, 이후 마일스톤 ID = 정보.
3. CLOSED 버그마다 회귀 시험이 있는지 확인(없으면 차단).

## 출력
| ID | 시험 위치 | 상태(COVERED / MISSING / LATER) |
요약: 차단 n건. 표를 그대로 증거 문서에 붙일 수 있게 쓴다.
