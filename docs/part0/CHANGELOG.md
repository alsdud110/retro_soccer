# CHANGELOG — docs/part0

## 0.10 — 2026-12-15 M0.1 안정화
- Codex M0 검수 R1~R3 수정(시험 실행기 매니페스트 대조·fail-fast 해제·새 체크아웃 임포트·타임아웃, SimClock 명세 일치). 자체 시험 24/24. 상세 `../part1/evidence/M0_1.md`. 이후 사용자 지시로 마일스톤별 검수·장문 보고 생략, M1~M8 연속 개발.

## 0.9 — 2026-12-15 (PART 1 M0 착수·완료 보고)
기획 단계 종료(G-01, Codex 한정 재검수 PASS: `review/CODEX_LIMITED_REVIEW_C02_C05_20261215.md`). 이후 개발 기록은 `../part1/evidence/Mx.md`에 남기고, 이 CHANGELOG에는 마일스톤 단위로만 적는다.
- M0: Git 기준 커밋, Godot 4.8 stable, gdUnit4 v6.2.3, `tuning.json`, PC 실행, Android 디버그 APK(에뮬레이터 설치 확인, 실기기 대기), Game Studios 선별 도입. 상세 `../part1/evidence/M0.md`.


## 0.8 — 2026-12-15 (Codex 최종 재검수 C02·C05 재수정, 마지막 기획 수정)
Codex 최종 재검수(CONDITIONAL PASS — C02 UNRESOLVED, C05 REGRESSION) 대응. 두 항목만 수정. **문서 반영이며 구현 검증은 M1.** 코드·게임 프로젝트 생성 없음.

### 변경
- `../part1/POC_CORE_SPEC.md` v1.1
  - §1.2 입력 판정기 전면 개정: 버튼별 누름·뗌·방향·횟수 기록, 틱 안 처리 순서, 확정 규칙 K1~K8, 단일 킥 발사 시점(확정과 뗌이 모두 충족된 첫 틱), 같은 버튼 반복·원투 소비, 킥 대기 잠금, B안 명시 조합
  - §1.8 자동 재생 시험 I01~I27(입력 이벤트·틱·기대 행동·발동 수)
  - §2.2 비행(`AIR`)/구름(`ROLL`) 상태 분리, 지면 접촉 사건·충돌 직전 수직 속도·반발 후 임계, 재비행, 관통 방지, 같은 시각 사건 순서
  - §2.2.1 적분을 반암시적 오일러 → 등가속 정확 적분으로 교체(기존 방식은 S12 허용오차 위반, Claude 발견)
  - §2.8 비행·구름 시험 P1~P8 신설, §4.4 S12가 P1 기대값을 쓰도록 정정
- `../part1/PART_1_POC_PLAN.md` v1.1 — M1 완료 기준에 I01~I27, P1~P8 추가
- `CODEX_REVIEW_RESOLUTION.md` — C02·C05 수정 전후·시험 명세·한정 재검수 요청 추가

### 승인 조건
- C02·C05 한정 Codex 재검수 통과 시 별도 기획 승인 없이 M0 착수(사용자 승인, 2026-12-15).


## 0.7 — 2026-12-15 (PART 0 FINAL: Codex 검수 반영, 개발 준비)
Codex 독립 검수(CONDITIONAL PASS, CRITICAL 0 / HIGH 7 / MEDIUM 8 / LOW 2) 지적 C01~C17 전부 반영. **문서 반영이며 구현·실기기 검증은 아니다.** 코드·게임 프로젝트 생성 없음.

### 추가
- `CODEX_REVIEW_RESOLUTION.md` — C01~C17 반영 여부·수정 위치·검증 마일스톤·남은 위험
- `../part1/POC_CORE_SPEC.md` — 입력 판정기(단타·홀드·연타·동시 입력, 대기창 30/50/80ms, 우선순위, 취소), 볼 물리·스윕 충돌, 종료 상태, GK 상태기계·AI 역할, 고정 상황 시험, 100경기 기준, 재현성, 실기기 측정·16KB 검사
- `../part1/GAME_STUDIOS_SETUP.md` — Claude Code Game Studios v1.3.0(커밋 abc0de7, MIT) 안전성·호환성 검토, 선별 도입안

### 변경
- `../part1/PART_1_POC_PLAN.md` v1.0 — 마일스톤 재배치(M0 Android 설치·증거 기반, M2 터치 오입력 실측), 필수/선택 분리, 증거 기준, 0달러 에셋 기본 경로, iOS 경로, 차지 표시 기본 OFF, gdUnit4 우선
- `USER_DECISIONS.md` — F-01~F-06 추가
- `PART_0_ORIGINAL_GAME_ANALYSIS.md` — 근거 등급 정정(C01), 인원 확정 조건(C08)
- `PART_0_TECHNICAL_FEASIBILITY.md` — 고정 간격·틱 수 구분(C10), 플랫폼 간 결정론 대책 보류 표시(C11)
- `PART_0_ASSET_PIPELINE.md` — "없음" → "미발견", PoC 도형·키포즈 경로(C12)
- `PART_0_COPYRIGHT_REVIEW.md` — 정책 링크 정정(C13), 결합 검토·국기 기록(C14)
- `PART_0_DEVELOPMENT_ROADMAP.md`, `PART_0_ENGINE_COMPARISON.md` — 폐기·보류 지시 표시(C11)
- `PART_0_5_REPORT.md` — "결정 전 기록" 표시, 근거 등급 정정
- `CODEX_REVIEW_PROMPT.md` — 재검수 대상·출력 파일명
- `_drafts/E_copyright.md`, `_drafts/P05_D_copyright_design.md` — 링크 정정(C13)

### Codex 지적 중 반박
- 없음. C13 링크 내용, C16 Apple 개인 기기 서명은 Codex 대조 결과를 채택(Claude 미재확인).


## 0.6 — 2026-12-15 (사용자 결정 반영, Codex 검수 준비)
사용자 지시(U0~U5, 추가 기술 결정, 모바일 조작 비교, Codex 검수 준비)에 따른 갱신. 코드·게임 프로젝트 생성 없음.

### 추가
- `USER_DECISIONS.md` — 사용자 결정 단일 기준(D-01~06, U0~U5, T-01~07, M-01)
- `CODEX_REVIEW_PROMPT.md` — Codex 독립 검수 실행 프롬프트(R1~R12, CRITICAL/HIGH/MEDIUM/LOW)
- `../part1/PART_1_POC_PLAN.md` — PoC 계획(범위, 인원 확인 시간 상한, 최소 구조, 0달러 에셋, 마일스톤 M0~M10, 테스트, 완료 기준)

### 변경
- PART 0 문서 6종: 상단에 `§U 사용자 결정 반영 (v0.6)` 추가, 변경 이력 0.6 행, 상태 표기 갱신
- `PART_0_COPYRIGHT_REVIEW.md` §P05-2: 차별화 수단에서 "게이지 도입" 삭제, "국가별 능력치 경향" 폐기 표기
- `CODEX_REVIEW_CHECKLIST.md`: 대상 문서 확대, P9 갱신, P11·P12 추가

### 결정으로 폐기·보류된 것
- 필살기 게이지, 국가별 능력치 경향(U1) → 폐기
- 국기 전면 금지(U2) → 게임 안 사용, 아이콘·스토어·로고 금지
- PoC 유료 에셋·구독(U5) → PoC 0달러
- PoC 플랫폼 간 결정론(정수 고정소수점·5환경 해시)(T-05) → 보류
- 별도 측정 단계 PART 0.6 → PoC와 병행, 시간 상한
- PoC iOS 검증 → 보류(macOS 필요, 개발자 프로그램 비용)

### 확인
- Godot 최신 정식 안정 버전: **4.8 stable(2026-12-10)**, 4.8.x 패치 없음, 4.8·4.7 완전 지원(공식 사이트 직접 조회 2026-12-15)


## 0.5 — 2026-12-15 (PART 0.5 보완)
사용자 PART 0.5 지시(잠정 승인, 6개 결정, A~D 조사)에 따른 보완. 개발·프로젝트 생성 없음.

### 추가
- `PART_0_5_REPORT.md` — PART 0.5 결과 보고서
- `CODEX_REVIEW_CHECKLIST.md` — Codex 독립 검수 체크리스트(부록 A: PART 0.5 집중 점검)
- `_drafts/P05_A_original_deep.md` — 원작 심층 문헌 조사(신규 1차 출처 3건)
- `_drafts/P05_A2_video_measurement.md` — 공개 영상 자동 측정 설계
- `_drafts/P05_B_asset_automation.md` — 에셋 자동화 설계, 상용 에셋 실조회
- `_drafts/P05_C_engine_reverify.md` — Godot 공식 문서 재검증
- `_drafts/P05_D_copyright_design.md` — 권리 범주별 경계와 독자 설계
- `_drafts/P05_Z_cross_review.md` — PART 0.5 교차검토(판정: 수정 후 승인 가능)

### 변경
| 문서 | 주요 변경 |
|---|---|
| `PART_0_ORIGINAL_GAME_ANALYSIS.md` | 전면 개정. 능력치 동일, 필살기 슬롯 고정·무제한, 공식 조작(홀드=궤도 높이, 사후 커브, C=디펜더 전환), GK 조종 불가, 카드 존재, 시점 4종, 경기 시간. N대N은 11대11 [추정]. 로컬 MAME 측정 → 공개 영상 측정. 핵심 출처 원문 직접 판독 기록(§11) |
| `PART_0_ENGINE_COMPARISON.md` | §P05: Godot 4.8 조건부 유지, 16KB 해소, #88954 리스크, 커스텀 템플릿 연쇄, Unity 6.7 LTS 트리거 |
| `PART_0_TECHNICAL_FEASIBILITY.md` | §P05: 인원 상한 시나리오, 결정론 범위, 성능 예산 통일·최악 장면, 조작 변환 보정 |
| `PART_0_ASSET_PIPELINE.md` | §P05: B안 권고, 라이선스 재검증, PCK 암호화 오류 정정, AI 생성 에셋 기준 통일, 애니 목록 보강 |
| `PART_0_COPYRIGHT_REVIEW.md` | §P05: 6범주 경계, 원작 사실과 충돌한 설계 정정, 재현/변경 경계안, 국기·영상 이용 리스크, 미조사 항목. 로컬 ROM 미사용 정정 |
| `PART_0_DEVELOPMENT_ROADMAP.md` | 단계표·측정 단계(PART 0.6)·스파이크(S1~S7)·승인 요청(U0~U5)·교차검토 반영 내역 개정 |

### 정정 (오류 수정)
- "PCK 암호화는 Godot export 옵션" → 커스텀 export 템플릿 컴파일 필요
- "필살기 슬롯 고정은 원작과 다른 독자 설계" → 원작도 슬롯 고정
- "홀드 = 세기"(일부 설계) → 공식 카드 기준 궤도 높이, 세기 여부 미확정
- HY-Motion 라이선스 출처 URL(404) → Hugging Face LICENSE
- Mixamo FAQ 등 보관본 출처 → [확인-보관본]

### 운영 원칙 추가
- 차단된 사이트는 우회하지 않고 "열람 불가"로 기록
- YouTube 썸네일 자동 조회 중단, 영상 다운로드·자동 재생 금지
- 영상 측정 작업 폴더는 ROM·MAME 보관 폴더와 분리

## 0.1 — 2026-12-15 (PART 0 최초 작성)
- 6개 문서 작성: 원작 분석, 기술 타당성, 엔진 비교, 에셋 파이프라인, 저작권 검토, 개발 로드맵
- 교차검토 `_drafts/Z_cross_review.md` 반영(모순 18건, 근거 약한 [확인] 21건, 스팟체크 15건)
