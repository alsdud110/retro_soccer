---
name: gs-test-setup
description: "retro-soccer의 gdUnit4 시험 환경을 점검·보수한다. 새 시험 폴더 추가, 러너 동작 확인, 빈 묶음·의도적 실패 검출 재확인."
argument-hint: "[check | add <폴더>]"
allowed-tools: Read, Glob, Grep, Write, Bash(tools/run_tests.sh*)
---

> 출처: Claude Code Game Studios v1.3.0(abc0de79) `.claude/skills/test-setup` 를 참고해 이 프로젝트용으로 축약·재작성. MIT — `.claude/THIRD_PARTY_NOTICES.md`. python·yaml-helper·훅·production/ 의존 없음.

# gs-test-setup

## 고정 사실
- 엔진 Godot 4.8 stable, 시험 도구 gdUnit4 v6.2.3(`game/addons/gdUnit4/`, 수정 금지). 대체안 GUT는 gdUnit4가 막힐 때만.
- 시험 위치 `game/tests/`(sim 단위 시험은 `game/tests/sim/`). 파일명 `*_test.gd`, `extends GdUnitTestSuite`.
- 실행은 항상 `tools/run_tests.sh [res://경로] [보고서폴더]`. gdUnit4는 시험 0건을 exit 0으로 끝내므로 이 래퍼가 exit 2로 바꾼다.

## check
1. `tools/run_tests.sh` → exit 0, executed ≥ 1.
2. `game/tests/m0_selfcheck/intentional_fail_test.gd.txt`를 `.gd`로 복사해 실행 → exit 100, 복사본 삭제.
3. 빈 폴더 대상 실행 → exit 2, 폴더 삭제.
4. 세 결과를 표로 보고. 하나라도 다르면 시험 환경 고장으로 보고하고 구현 작업을 멈춘다.

## add <폴더>
- `game/tests/<폴더>/`를 만들고 최소 시험 1개를 둔다. 빈 폴더를 남기지 않는다.
