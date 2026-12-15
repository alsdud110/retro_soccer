---
name: gs-bug-report
description: "구조화된 버그 기록을 docs/part1/bugs/에 만든다. 재현 입력열·틱·기대/실제·심각도."
argument-hint: "[설명] | verify <BUG-ID> | close <BUG-ID>"
allowed-tools: Read, Glob, Grep, Write, Edit
---

> 출처: Claude Code Game Studios v1.3.0(abc0de79) `.claude/skills/bug-report` 를 참고해 이 프로젝트용으로 축약·재작성. MIT — `.claude/THIRD_PARTY_NOTICES.md`. python·yaml-helper·훅·production/ 의존 없음.

# gs-bug-report

파일: `docs/part1/bugs/BUG-<3자리 번호>.md`(번호는 기존 최대 + 1).

```
# BUG-NNN <한 줄 요약>
- 상태: OPEN | FIXED | CLOSED   · 심각도: S1 차단 / S2 주요 / S3 경미
- 발견: <날짜> <마일스톤> <발견 경로(시험 ID·실측)>
- 환경: Godot 4.8 / Windows | Android(<기기>)
## 재현
입력 이벤트 열(틱 번호 포함) 또는 시험 ID와 시드
## 기대(명세 절) / 실제
## 원인(알게 되면) / 수정 커밋
## 회귀 시험: <파일::함수>
```
- verify: 회귀 시험이 수정 전 실패·수정 후 통과했는지 기록 후 FIXED.
- close: 다음 스모크 통과 확인 후 CLOSED. 회귀 시험 없으면 닫지 않는다.
