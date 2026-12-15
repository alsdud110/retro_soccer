---
name: gs-code-review
description: "retro-soccer 코드 리뷰: sim/View 분리, 결정성, 정적 타입, 명세 일치. 내장 /code-review(버그 탐색)와 별개로 구조 규칙을 본다."
argument-hint: "[파일 또는 폴더]"
allowed-tools: Read, Glob, Grep, Bash(git log *), Bash(git diff *)
---

> 출처: Claude Code Game Studios v1.3.0(abc0de79) `.claude/skills/code-review` 를 참고해 이 프로젝트용으로 축약·재작성. MIT — `.claude/THIRD_PARTY_NOTICES.md`. python·yaml-helper·훅·production/ 의존 없음.

# gs-code-review

## 프로젝트 규칙(위반 = 차단)
1. `game/src/sim/`은 Node·Node3D·SceneTree·Input·엔진 물리·`randf()`(전역 난수)를 참조하지 않는다. 난수는 시드 PRNG 객체로만.
2. sim은 고정 60Hz 틱으로만 진행. 프레임 delta를 sim 계산에 직접 쓰지 않는다(`SimClock`만 예외).
3. View(`game/src/view/`)는 sim 상태를 읽기만 한다.
4. 조정 값은 `game/config/tuning.json`(도입 후)에서 읽고 코드에 숫자를 박지 않는다(명세 상수 r, 골대 크기는 예외).
5. 정적 타입 지정(`var x: int`, 반환 타입) 필수.
6. 명세 규칙을 구현한 함수에는 명세 절(`# spec §1.2.3 K8`)을 단다.

## 절차
1. 대상 파일을 읽고 규칙 1~6 점검(`grep -nE "Node|Input\.|randf|randi" game/src/sim`).
2. 명세와 다르게 구현한 곳을 찾는다(명세가 우선, 차이는 버그).
3. 출력: | 파일:줄 | 규칙 | 문제 | 제안 | , 마지막에 판정 APPROVED / CHANGES REQUIRED.
