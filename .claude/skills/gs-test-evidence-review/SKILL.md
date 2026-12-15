---
name: gs-test-evidence-review
description: "시험이 존재하는지가 아니라 제대로 판정하는지 검토한다: 기대값 출처, 단언 범위, 경계값, 발동 횟수 검사."
argument-hint: "[파일 또는 폴더]"
allowed-tools: Read, Glob, Grep
---

> 출처: Claude Code Game Studios v1.3.0(abc0de79) `.claude/skills/test-evidence-review` 를 참고해 이 프로젝트용으로 축약·재작성. MIT — `.claude/THIRD_PARTY_NOTICES.md`. python·yaml-helper·훅·production/ 의존 없음.

# gs-test-evidence-review

시험 파일마다 다음을 본다. 판정: ADEQUATE / INCOMPLETE / MISSING.

| 항목 | 기준 |
|---|---|
| 기대값 출처 | 기대값이 명세 표·수식에서 왔고 시험에 ID(`# spec: P5`)가 있다. **구현을 돌려 나온 값을 기대값으로 박은 시험은 INCOMPLETE** |
| 허용오차 | 명세 허용오차와 같다(더 느슨하면 INCOMPLETE) |
| 발동 횟수 | 입력 시험은 기대 명령 횟수와 **나머지 명령 0회**를 모두 단언 |
| 상태 단언 | 물리 시험은 위치뿐 아니라 상태(`AIR`/`ROLL`)도 단언 |
| 경계 | 경계값 시험(W−1/W/W+1 등)이 실제 경계 틱을 쓴다 |
| 결정성 | 무작위 시험은 시드 고정 |
| 실패 가능성 | 단언이 항상 참이 되는 구조(빈 루프, 조건부 단언)가 없다 |

출력은 파일별 판정 + 근거 줄 번호. 코드를 고치지 않는다.
