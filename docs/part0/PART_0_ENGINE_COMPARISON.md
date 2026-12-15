# PART 0 — 엔진 비교 (Godot 4 / Unity / Unreal Engine)

> 작성일 2026-12-15 · 상태: 문서 버전 0.7 · Codex 지적 반영 완료, 재검수·개발 착수 승인 대기 · 요청 항목 10
> 태그: **[확인]** 출처로 검증 / **[추정]** 근거 있는 추론 / **[설계안]** 팀 판단
> 상세 근거: `_drafts/C_engine_feasibility.md`, 교차검토 `_drafts/Z_cross_review.md`(스팟체크 S5~S8)

---


## 변경 이력
| 버전 | 날짜 | 변경 |
|---|---|---|
| 0.1 | 2026-12-15 | PART 0 최초 작성 |
| **0.5** | 2026-12-15 | PART 0.5 공식 문서 재검증 반영(아래 §P05). 16KB 차단 해소, Compatibility 스키닝 리스크 추가, 커스텀 템플릿 연쇄 리스크 추가, Unity 전환 트리거 구체화. 결론 **조건부 유지**. 상세: `_drafts/P05_C_engine_reverify.md` |
| **0.6** | 2026-12-15 | 사용자 결정 U0~U5·T-01~T-07·M-01 반영(문서 상단 §U). 기준 문서 `USER_DECISIONS.md` |
| **0.7** | 2026-12-15 | Codex 검수 지적 반영(`CODEX_REVIEW_RESOLUTION.md`). 문서 반영만이며 구현·실기기 검증은 PoC 마일스톤에서 수행 |

## §U. 사용자 결정 반영 (v0.6, 2026-12-15) — `USER_DECISIONS.md` 우선
- **T-01 재확인**: Godot **4.8 stable, 2026-12-10**. 4.8.x 패치 없음. 4.8·4.7 완전 지원, 4.6 부분 지원. 출처(조회 2026-12-15): https://godotengine.org/download/windows/ , https://godotengine.org/blog/release/ , https://docs.godotengine.org/en/stable/about/release_policy.html [확인-공식]
- T-02 출시 플랫폼 Android·iOS 유지, T-03 초기 개발·테스트는 PC.
- 엔진 확정용 스파이크는 PoC 마일스톤에 흡수한다(Android 빌드·16KB 검사 = M9, 성능 여유 = M10). **iOS 검증은 PoC에서 보류**(macOS 필요, 개발자 프로그램 비용은 예산 0 밖) → `../part1/PART_1_POC_PLAN.md` §1.3.

## §P05. PART 0.5 재검증 결과 (이 절이 아래 본문보다 우선한다)

| # | 항목 | PART 0 | PART 0.5 결론 | 태그 |
|---|---|---|---|---|
| 1 | 최신 안정 버전 | Godot 4.8 | **4.8 stable(2026-12-10)**. 4.8.1 미출시. 4.8·4.7 완전 지원, 4.6 부분 지원. **LTS 없음**, 마이너 릴리스 연 2~3회 | [확인-공식] godotengine.org/download, docs release_policy |
| 2 | Android 16KB 페이지 | [미확인, 차단] | **Godot 4.5부터 기본 지원**(PR #106358, NDK r28). 4.8 템플릿은 NDK r29·AGP 8.13.2. 남은 위험은 서드파티 .so와 .NET 부산물 → 실빌드 검사(S4)로 종결 | [확인-공식] |
| 3 | Play target API | 36 필요 | 4.8 Gradle 템플릿 기본값 compileSdk 36 / targetSdk 36 / minSdk 24 | [확인-공식 소스] |
| 4 | iOS | macOS 필요 | 기본 드라이버 **Metal 네이티브**, 최소 iOS 15.0, **PrivacyInfo.xcprivacy를 export에서 생성**. 필요한 최소 Xcode 버전은 공식 문서에 없음 [미확인] | [확인-공식] |
| 5 | 스키닝 | 경로 미확인 | 두 렌더러 모두 GPU(Mobile=컴퓨트 셰이더, Compatibility=트랜스폼 피드백) | [확인-공식 소스, 태그 4.8-stable] |
| 6 | **새 리스크** | — | **Compatibility(OpenGL) 스키닝 성능 이슈 #88954 미해결**. "저사양은 Compatibility로 폴백" 전략이 성립하는지 모름 → S1에서 두 렌더러 각각 실측 | [확인-공식 이슈] |
| 7 | **새 리스크** | — | **커스텀 빌드 연쇄**: PCK 암호화(에셋 추출 방지용)는 export 옵션만으로 안 되고 **export 템플릿을 직접 컴파일**해야 한다. sim 코어 C++ GDExtension도 같은 부담. 이를 택하면 16KB·iOS 검증을 커스텀 빌드로 다시 한다 | [확인-공식] Godot 문서 "compiling with script encryption key" |
| 8 | Godot C# | 모바일 [추정] | Android·iOS 모두 **experimental**(4.8 문서) → sim 코어는 GDScript, 성능 미달 시 C++ GDExtension | [확인-공식] |
| 9 | Unity 대체 | 6.x | **Unity 6.7 LTS**(2026-12-09, 2년 지원). 16KB는 6000.0.38f1+ | [확인-공식] |

**전환 트리거** [설계안]: T1 성능(최적화 사다리 + VAT 후에도 중급 60fps/저사양 30fps 미달), T2 애니메이션 품질(사람 게이트 2회 개선 후 미달), T3 플랫폼(엔진 원인 크래시를 스파이크 기간 내 우회 불가), T4 스토어 정책 미대응. 전환 비용은 스파이크 중 1~2주, 수직 슬라이스 후 4~8주 [추정, 근거 데이터 없음].

**판단: Godot 4.8 조건부 유지.** 스파이크는 4.8.0, 프로덕션은 4.8.1 이상으로 고정한다. 철회 조건은 T1~T3.

> 아래 PART 0 본문 중 §4의 "16KB 차단 확인"은 위 §P05-2로 대체한다.

---

## 0. 결론

**권고(확정 아님): Godot 4.8 + 엔진과 분리한 결정론적 시뮬레이션 코어 + 정적 타입 GDScript.**
- 차선: Unity 6.7 LTS. Unreal: 제외 권고.
- 이 결정은 **"AI 에이전트가 텍스트로 다루기 쉬운가"에 높은 가중치를 둔 결과**다. 가중치를 바꾸면 Unity가 앞설 수 있다(§3 민감도).
- 엔진 확정은 PART 1 기술 스파이크 3종(+차단 확인 2건) 통과 후에 한다(`PART_0_DEVELOPMENT_ROADMAP.md` §2).

---

## 1. 현재 버전 (2026-12-15)

| 엔진 | 버전 | 태그 |
|---|---|---|
| Godot | 4.8 (2026-12-10). 이전 4.7.2(2026-08-18) | [확인] 교차검토 재확인 |
| Unity | 6.7 LTS (2026-12-09), 2년 지원. Unity 7은 2027년 초 예정(CoreCLR). "Unity 6 계열 완결"로 표현됨 | [확인]. "마지막 Unity 6"는 블로그에 명시 없음 → [추정] |
| Unreal | 5.8 (2026-06). UE5의 마지막 메이저로 계획 | [확인] |

---

## 2. 기준별 비교

| 기준 | Godot 4.8 | Unity 6.7 LTS | Unreal 5.8 |
|---|---|---|---|
| 모바일 export | Android/iOS 정식. AAB는 Gradle 빌드 필요. iOS는 macOS+Xcode 필수 [확인] | 업계 표준. 6.7에서 Compile/Target API 분리, edge-to-edge 등 [확인] | 지원하나 APK 크기 축소가 어렵다고 Epic 문서가 언급 [확인] |
| 빌드 크기 | 빈 프로젝트 APK 약 35~50MB 보고, 커스텀 템플릿으로 축소 가능 | 약 32~60MB 보고 | 보고 편차 큼(대부분 UE4 시기) — 셋 다 포럼 수준 [확인-포럼] |
| 로우폴리 3D | Mobile/Compatibility 렌더러. 구형 기기엔 Compatibility 권장 [확인] | URP 주력 [확인], 모바일 레퍼런스 최다 [추정] | 고급 기능 중심, 이 게임에는 과함 [추정] |
| 물리 결정론 | Jolt 기본, Jolt 측이 결정론 의존 금지 명시 [확인] | 다른 CPU 아키텍처에서 결과가 다를 수 있다고 공식 페이지 기재 [확인] | 보장 안 함 [추정] |
| 애니메이션 | AnimationTree·BoneMap 리타겟. 툴링 깊이는 얕음 [추정] | Mecanim Humanoid, 업계 표준 [추정] | 가장 강력(IK Retargeter, Control Rig) [확인] |
| **텍스트 포맷(AI 편집성)** | `.tscn/.tres` 텍스트, VCS 친화적이라고 공식 문서 명시 [확인] | 기본 Force Text(YAML). GUID/fileID 참조 때문에 직접 편집 시 깨지기 쉬움 [추정] | `.uasset` 바이너리, 텍스트화 계획 없음(Epic 답변) [확인] |
| **CLI/헤드리스** | `--headless`, export, `--write-movie`, gdUnit4 GitHub Action [확인] | `-batchmode -runTests` [확인]. 6.7 "Unity CLI"로 코딩 에이전트가 프로젝트 조작, Headless Linux Editor(What's New 문서) [확인]. 성숙도 [미확인] | Automation/Gauntlet, 빌드 무거움 [확인/추정] |
| 라이선스·비용 | MIT, 로열티 없음 | Personal 매출+펀딩 20만 달러까지 무료, Pro 좌석당 연 2,310달러(2026-01-12 5% 인상). Runtime Fee 2024-09-12 폐지 [확인] | 제품별 매출 100만 달러 초과분 5%(Launch Everywhere 3.5%) [확인] |
| 콘솔 | 서드파티 포팅사 필요 [추정] | 공식 [추정] | 공식 [추정] |

---

## 3. 가중치 점수 [설계안]

| 기준 | 가중치 | Godot | Unity | Unreal |
|---|---:|---:|---:|---:|
| AI 친화성(텍스트 포맷 + CLI 빌드·테스트) | 25 | 5 | 3.5 | 1 |
| 모바일 export·빌드 크기 | 15 | 4 | 5 | 2 |
| 로우폴리 3D 렌더링 | 10 | 4 | 5 | 3 |
| 물리·결정론(커스텀 코어 전제) | 10 | 3 | 3 | 3 |
| 애니메이션 | 10 | 3 | 5 | 5 |
| 터치 입력 | 5 | 3 | 4 | 3 |
| 라이선스·비용 예측성 | 10 | 5 | 4 | 3 |
| 생태계·레퍼런스 | 10 | 3 | 5 | 4 |
| 장기 버전 리스크 | 5 | 3 | 3 | 3 |
| **합계(100점)** | | **85.0** | **83.5** | **53.0** |

**민감도**: 차이는 1.5점이다. AI 친화성을 15로 낮추고 애니메이션을 20으로 올리면 Unity가 앞선다. 즉 이 결정은 "바이브 코딩을 최우선 제약으로 두는가"에 달렸다. 이 프로젝트는 그것이 전제이므로 Godot을 권고한다.

---

## 4. 엔진 확정 조건 [설계안]

**차단 확인(통과 못 하면 Godot 불가)** — 교차검토에서 승격
1. Godot 4.8 Android 엔진 바이너리의 **16KB 페이지 정렬 지원** (Google Play: 미지원 업데이트는 2027-02-01부터 출시 불가 [확인])
2. GDScript 기본이므로 C# 모바일 지원은 차단 아님. 단 C# 사용 시 지원 상태 확인.

**기술 스파이크**
- S1: 스킨드 메시 25개 저사양/중급 Android 실측(중급 60fps, 저사양 30fps)
- S2: iOS CI 서명 → TestFlight end-to-end
- ~~S3: 고정소수점 볼 물리 골든 테스트, 플랫폼 간 상태 해시 일치~~ **[보류: T-05]** — PoC 기준은 `../part1/PART_1_POC_PLAN.md`

**Unity 전환 트리거**: S1이 최적화 후에도 실패, 또는 애니메이션 품질 요구를 Godot 툴링으로 감당 못 함. 시뮬레이션 코어를 분리해 두므로 전환 비용은 렌더·입력·애니메이션 층으로 한정된다.

**버전 정책 (교차검토 R6 반영)**: "고정"은 **연 1회 계획된 업그레이드**(Google Play의 매년 target API 상향 대응) + 리플레이 해시 회귀 테스트로 검증하는 방식으로 운영한다.

**Unreal 제외 이유**: 바이너리 에셋으로 AI 편집·리뷰 불가, 모바일 빌드 크기, 게임 규모 대비 과한 사양.

---

## 5. 출처 (접속일 2026-12-15)

- Godot 릴리스: https://godotengine.org/blog/release , https://godotengine.org/releases/4.8/
- Godot Android/iOS export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html , https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
- Godot 렌더러: https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html
- Godot TSCN 포맷: https://docs.godotengine.org/en/stable/engine_details/file_formats/tscn.html
- Godot CLI: https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html
- Godot 크기 최적화: https://docs.godotengine.org/en/stable/engine_details/development/compiling/optimizing_for_size.html
- Godot Jolt 결정론 면책: https://github.com/godot-jolt/godot-jolt
- gdUnit4 Action: https://github.com/MikeSchulze/gdUnit4-action
- Unity 6.7 LTS: https://unity.com/blog/unity-6.7-lts-is-now-available , https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity67
- Unity 테스트 CLI: https://docs.unity.com/en-us/engine/6000.3/manual/programming-environment/test-framework-introduction/running-tests/run-tests-from-command-line
- Unity Force Text: https://docs.unity.com/en-us/engine/current/manual/unity-editor/editor-settings-reference/comp-manager-group/class-editor-manager
- Unity 물리 결정론: https://unity.com/solutions/programming-physics
- Unity 가격: https://unity.com/products/pricing-updates , Runtime Fee 폐지: https://unity.com/blog/unity-is-canceling-the-runtime-fee
- Unreal 5.8: https://www.unrealengine.com/news/unreal-engine-5-8-is-now-available
- Unreal 라이선스: https://www.unrealengine.com/license , https://www.unrealengine.com/news/unreal-engines-improved-royalty-reporting-system
- Unreal 바이너리 에셋: https://forums.unrealengine.com/t/feedback-why-are-development-assets-stored-in-a-binary-format/275197
- Unreal Android 크기: https://dev.epicgames.com/documentation/unreal-engine/reducing-android-binary-size-in-unreal-engine-projects
- 빌드 크기 포럼: https://forum.godotengine.org/t/game-size-too-big-compared-to-apk/39416 , https://discussions.unity.com/t/libil2cpp-so-is-too-big/1603857
- 16KB 페이지: https://developer.android.com/guide/practices/page-sizes
- 전체 37개 출처 목록: `_drafts/C_engine_feasibility.md` §7
