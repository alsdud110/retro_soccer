---
name: gs-test-setup
description: "retro-soccer의 gdUnit4 시험 환경을 점검·보수한다. 새 시험 폴더 추가, 러너 동작 확인, 빈 묶음·의도적 실패 검출 재확인."
argument-hint: "[check | add <폴더>]"
allowed-tools: Read, Glob, Grep, Write, Bash(tools/run_tests.sh*), Bash(tools/selftest_runner.sh*)
---

> 출처: Claude Code Game Studios v1.3.0(abc0de79) `.claude/skills/test-setup` 를 참고해 이 프로젝트용으로 축약·재작성. MIT — `.claude/THIRD_PARTY_NOTICES.md`. python·yaml-helper·훅·production/ 의존 없음.

# gs-test-setup

## 고정 사실
- 엔진 Godot 4.8 stable, 시험 도구 gdUnit4 v6.2.3(`game/addons/gdUnit4/`, 수정 금지). 대체안 GUT는 gdUnit4가 막힐 때만.
- 시험 위치 `game/tests/`(sim 단위 시험은 `game/tests/sim/`). 파일명 `*_test.gd`, `extends GdUnitTestSuite`.
- 실행은 항상 `tools/run_tests.sh`(전체) 또는 `tools/run_tests.sh --partial <res://경로>`(부분, 전체 검증 아님). 새 체크아웃은 래퍼가 임포트부터 자동 수행한다.
- 기대 시험 목록은 `game/tests/TEST_MANIFEST.txt`. 시험을 추가·삭제하면 `tools/run_tests.sh --update-manifest` 후 diff를 확인하고 커밋한다. 결과 XML이 이 목록과 정확히 같아야 FULL_PASS.

## check
1. `tools/selftest_runner.sh <로그>` → 모든 시나리오 일치(정상·누락·실패·빈 묶음·강제 종료·보고서 손상·부분 실행·신규 시험·중복·건너뜀).
2. 하나라도 불일치하면 시험 환경 고장으로 보고하고 구현 작업을 멈춘다.

## add <폴더>
- `game/tests/<폴더>/`를 만들고 최소 시험 1개를 둔 뒤 `--update-manifest`. 빈 폴더를 남기지 않는다.
