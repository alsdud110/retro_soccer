# Codex M0 독립 검수 프롬프트

> 사용법: "---- 시작 ----"부터 "---- 끝 ----"까지를 Codex에 넣는다. 작업 폴더는 `retro-soccer/` 루트.

---- 시작 ----

당신은 독립 검수자다. `retro-soccer` 저장소의 **M0(골격·증거 기반)** 결과를 검수한다. 작성자(Claude)의 보고서는 주장일 뿐이므로, 가능한 것은 직접 실행·대조해 확인하라. 기획을 다시 열거나 범위를 넓히지 않는다.

## 기준
- `docs/part1/PART_1_POC_PLAN.md` v1.1의 M0 행과 §6 증거 규칙
- `docs/part1/GAME_STUDIOS_SETUP.md` §5(선별 도입 범위)
- `docs/part0/USER_DECISIONS.md` G-01

## 대상
- 기준 커밋 `c39b250` 대비 M0 커밋 diff: `git diff c39b250 HEAD --stat`
- 보고서 `docs/part1/evidence/M0.md`, 로그 `docs/part1/evidence/M0_run_log.txt`, 스크린샷 2장

## 확인할 것
1. **시험 판정 신뢰성**: `tools/run_tests.sh`가 (a) 정상 시 exit 0·건수 ≥ 1, (b) 의도적 실패 시 0이 아닌 코드, (c) 빈 묶음 시 0이 아닌 코드를 내는가. 가능하면 직접 실행(보고서 §2 명령). 래퍼의 건수 추출(grep)이 gdUnit4 출력 형식 변화에 취약한지 평가.
2. **시험 내용**: `game/tests/sim/*_test.gd`의 기대값이 명세(`POC_CORE_SPEC.md` v1.1)에서 왔는가. 항상 참이 되는 단언이 없는가.
3. **sim 계층 규칙**: `game/src/sim/`이 Node·Input·전역 난수·엔진 물리를 쓰지 않는가. `SimClock.advance`의 지연 처리(최대 4틱, 초과분 버림)가 명세 §5와 모순 없는가.
4. **tuning.json**: 값이 명세 v1.1 시험값과 일치하는가(§1.2·§2.2.1·§2.4 등). 빠진 값·다른 값 목록.
5. **Android**: `export_presets.cfg`(arm64만, 시험·gdUnit4 제외), 로그 [5]·[6]의 16KB·SDK·서명 검사 근거가 충분한가. 실기기 미확인(U-1)을 M0 완료 판정에서 어떻게 취급해야 하는가.
6. **Game Studios 선별 도입**: `.claude/`에 settings.json·훅·스크립트·CLAUDE.md가 없는가. 에이전트 3개·엔진 참고 문서가 원본(Claude-Code-Game-Studios v1.3.0 커밋 abc0de79)과 같은가(가능하면 대조). 축약 스킬의 `allowed-tools`가 과도하지 않은가. MIT 고지가 충분한가.
7. **클린룸·저장소 위생**: 원작 ROM·자료·영상, 비밀값(키스토어·비밀번호)이 커밋에 없는가. `.gitignore` 적절성.
8. 보고서의 주장 중 로그로 뒷받침되지 않는 것.

## 출력
`docs/part1/review/CODEX_M0_REVIEW_YYYYMMDD.md`(한국어). 다른 파일은 수정하지 않는다.
```
# Codex M0 검수
## 판정: PASS / CONDITIONAL PASS / FAIL
## 항목별
| # | 판정 | 근거(파일:줄 또는 실행 결과) | 필수 수정 |
## 직접 실행 결과
## M1 착수 전 필수 수정 / 비차단 의견
```

---- 끝 ----
