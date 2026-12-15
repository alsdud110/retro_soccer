---
name: gs-smoke-check
description: "헤드리스 스모크 게이트: 전체 시험 + PC 부팅 + (가능하면) Android 내보내기. 하나라도 실패하면 다음 마일스톤 진행 금지."
argument-hint: "[quick | full]"
allowed-tools: Read, Glob, Grep, Write, Bash(tools/run_tests.sh), Bash(timeout 60 */Godot_v4.8-stable_win64_console.exe --path . --quit-after 300*)
---

> 출처: Claude Code Game Studios v1.3.0(abc0de79) `.claude/skills/smoke-check` 를 참고해 이 프로젝트용으로 축약·재작성. MIT — `.claude/THIRD_PARTY_NOTICES.md`. python·yaml-helper·훅·production/ 의존 없음.

# gs-smoke-check

GODOT=`V:/intellij/tools/godot/4.8-stable/Godot_v4.8-stable_win64_console.exe`(없으면 `GODOT_BIN`).

| 단계 | 명령(작업 폴더 `game/`) | 통과 |
|---|---|---|
| 1 시험 | `tools/run_tests.sh`(저장소 루트, 인자 없음 = 전체) | exit 0 그리고 출력 `판정 FULL_PASS`. `PARTIAL_PASS`는 스모크 통과가 아니다 |
| 2 PC 부팅 | `timeout 60 $GODOT --path . --quit-after 300` | exit 0, 로그에 `[M0] boot ok`(또는 이후 마일스톤의 부팅 표식) |
| 3 Android(full만) | `$GODOT --headless --path . --export-debug "Android" ../build/android/<이름>.apk` | exit 0, APK 생성, `zipalign -c -P 16 -v 4` 통과 |

- quick = 1·2, full = 1·2·3.
- 결과는 `docs/part1/evidence/<마일스톤>.md`의 "스모크" 절에 명령·exit·핵심 로그 줄로 남긴다. 통과를 추정해서 쓰지 않는다.
- 오디오 장치 없음(WASAPI) 오류는 이 PC의 알려진 환경 문제로 비차단.
