# C. 엔진 선정 · 바이브 코딩 타당성 · 모바일 성능/배포 (Part 0 초안)

- 작성: Technical Director (리서치 에이전트) / 작성일: 2026-12-15
- 범위: 항목 10(엔진 비교), 항목 11(AI 에이전트 주도 개발의 타당성·한계), 항목 15(모바일 성능·배포)
- 태그 규칙: **[확인]** 출처 URL 있음 / **[추정]** 근거 명시, 검증 필요 / **[설계안]** 우리 팀 제안
- 전제: 오리지널 IP 모바일 축구 게임(iOS+Android, 최종 11v11). Tecmo World Cup '98(Sega ST-V, 320x224, 약 60Hz, 8방향 스틱+4버튼)의 조작감과 로우폴리 레트로 3D 룩을 계승. Claude Code가 구현하고 OpenAI Codex가 리뷰.
- 이 문서는 조사 결과이며 코드나 프로젝트를 만들지 않았다.

---

## 0. 요약 (TL;DR)

| 항목 | 결론 |
|---|---|
| 추천 엔진 (**권고안**) | **Godot 4.8** 버전을 고정해 사용하고, 시뮬레이션 코어는 엔진과 분리한 결정론적 코드로 작성 |
| 차선 | Unity 6.7 LTS. 애니메이션·아트 툴링이 병목이 되면 전환을 검토하되, Unity 7(2027 초 예정) 전환 리스크를 감안 |
| 비추천 | Unreal Engine 5.8. 바이너리 `.uasset`, 모바일 빌드 크기, 저폴리 레트로 게임에는 과한 사양 |
| 바이브 코딩 타당성 | 게임 로직·AI·테스트·물리 튜닝은 높음. 게임 필, 애니메이션, 비주얼 튜닝, iOS 서명은 사람이 판단하고 처리해야 함 |
| 성능 목표 (**설계안**) | 중급 Android 60fps, 저사양 30fps 폴백. 3D는 저해상도 내부 렌더 후 업스케일하는 방식이 레트로 룩과 성능에 동시에 맞음 |
| 배포 핵심 | Android: target API 36, 16KB 페이지 대응(2027-02-01). iOS: Xcode 26 / iOS 26 SDK 이상, 프라이버시 매니페스트, macOS CI |

---

## 1. 현재 버전 현황 (2026-12-15 기준)

| 엔진 | 최신 버전 | 근거 |
|---|---|---|
| Godot | 4.8 (2026-12-10 발표). 4.7.2(2026-08-18), 4.6.3(2026-05-20) | [확인] https://godotengine.org/blog/release |
| Unity | 6.7 LTS (2026-12-09). Unity 6 계열의 마지막 버전이며 2년 지원. Unity 7은 2027년 초 예정(CoreCLR 기반) | [확인] https://unity.com/blog/unity-6.7-lts-is-now-available |
| Unity (참고) | 6.3 LTS(2025-12-04, 2027-12까지 지원), 6.5(2026-06-15, Supported) | [확인] https://unity.com/blog/unity-6-3-lts-is-now-available , https://unity.com/kr/releases/editor/whats-new/6000.5.0f1 |
| Unreal | 5.8 (포럼 공지 2026-06-17, 뉴스 2026-06-23). UE5의 마지막 메이저로 계획되어 있고 Epic은 UE6에 집중 | [확인] https://www.unrealengine.com/news/unreal-engine-5-8-is-now-available |

> 주의: 세 엔진 모두 2026~2027년에 큰 전환점(Godot 4.x의 빠른 마이너 릴리스, Unity 7, UE6)이 있다. 어떤 엔진을 고르든 버전을 고정하고 업그레이드는 계획된 마일스톤에서만 하는 것을 **[설계안]**으로 둔다.

---

## 2. 항목 10 — 엔진 비교

### 2.1 기준별 비교표

| 기준 | Godot 4.8 | Unity 6.7 LTS | Unreal 5.8 |
|---|---|---|---|
| **모바일 export 성숙도** | Android/iOS 정식 지원. AAB는 Gradle 커스텀 빌드가 필요 [확인 ①]. iOS는 macOS+Xcode에서만 export 가능하며, 결과물은 Xcode 프로젝트 [확인 ②]. 4.8에서 Android AAR export 추가 [확인 ③] | 업계 표준 수준. 6.7에서 Android Compile API Level과 Target API Level 설정 분리, edge-to-edge 지원, Swift Xcode 프로젝트 타입 정식화 [확인 ④] | 지원은 하지만 Epic 문서도 "Google Play 100MB 제한 아래로 APK를 줄이는 것은 어려울 수 있다"고 명시 [확인 ⑤] |
| **빌드 크기(빈 프로젝트)** | 표준 엔진 빌드 약 19MB, 모듈을 빼면 약 13MB(메인테이너 포럼 코멘트). 실측 APK 보고는 35~50MB까지 다양 [확인 ⑥, 포럼 수준]. `optimize=size_extra`(4.5+)로 커스텀 템플릿 빌드 가능 [확인 ⑦] | Unity 6, ARM64 단일, 엔진 코드 스트리핑 시 APK 약 31.8MB(포럼 실측). 다른 보고는 37~60MB [확인 ⑧, 포럼 수준]. 공식 문서: iOS 빈 프로젝트 약 20MB [확인 ⑨] | 포럼 보고가 25MB+OBB 19MB부터 150~170MB까지 편차가 큼. 대부분 UE4 시기 자료 [확인 ⑤, 포럼 수준] |
| **2.5D/로우폴리 3D** | Mobile 렌더러(Vulkan/D3D12/Metal 필요)와 Compatibility 렌더러(OpenGL, 구형 모바일용). 공식 문서는 구형 기기에는 Compatibility를 권장 [확인 ⑩]. 4.8에서 ASTC 6x6, 텍스처 mip 스트리밍 추가 [확인 ③] | URP가 주력이고 HDRP는 유지보수 모드 [확인 ⑪]. 모바일 레퍼런스가 가장 많음 | Mobile renderer, Substrate 모바일 대응 [확인 ⑫]. 고급 기능 중심이라 레트로 로우폴리에는 과한 사양 [추정] |
| **물리 / 결정론** | 4.6부터 신규 3D 프로젝트 기본이 Jolt [확인 ⑬]. Godot Jolt 측은 "결정론에 의존하지 말 것"이라고 명시 [확인 ⑭]. 결정론이 필수라면 Rapier 플러그인이 크로스플랫폼 결정론을 주장(서드파티) [확인 ⑮] | PhysX는 같은 기기에서만 재현 가능(Enhanced Determinism, 2차 인용). Unity Physics/Havok도 CPU 아키텍처가 다르면 결과가 다를 수 있다고 공식 페이지에 기재 [확인 ⑯] | Chaos. 크로스플랫폼 결정론은 보장하지 않는 것으로 봄 [추정: 범용 float 물리엔진의 일반적 특성] |
| **고정 타임스텝** | `physics_ticks_per_second` 설정, `--fixed-fps` CLI 옵션 [확인 ⑰] | `Time.fixedDeltaTime`, `Physics.Simulate` 수동 스텝 [추정: 잘 알려진 API, 이번에 재확인하지 않음] | Substepping 지원 [추정] |
| **터치 / 가상 조이스틱** | 터치 이벤트 기본 제공. 4.8에서 `long_press` 추가 [확인 ③]. 가상 조이스틱은 직접 구현하거나 에셋 사용 [추정] | Input System + On-Screen Stick 컴포넌트 [추정: 패키지 문서 기준, 재확인 필요] | Virtual Joystick 기본 제공 [추정] |
| **애니메이션 (리타겟/상태머신)** | AnimationTree(상태머신, BlendSpace), 리타겟(BoneMap). 4.8에서 BlendSpace/Transition 신호와 Makima 보간 추가 [확인 ③]. Unity·UE보다 툴링 깊이는 얕음 [추정] | Mecanim Humanoid 리타겟과 Animator 상태머신. 업계 표준 [추정: 공지된 기능] | 가장 강력함(IK Retargeter, Control Rig). 5.8에서 애니메이션 툴 강화 [확인 ⑫'] |
| **텍스트 씬/에셋 포맷** | `.tscn/.tres`는 텍스트이며 "대부분 사람이 읽을 수 있고 VCS로 관리하기 쉬움" [확인 ⑱]. AI가 직접 편집하기 가장 쉬움 | 기본값 Force Text(YAML) [확인 ⑲]. 다만 fileID와 GUID 참조, `.meta` 파일 때문에 AI가 직접 편집하면 깨지기 쉬움 [추정: YAML 구조 특성] | `.uasset/.umap`은 바이너리. Epic 직원이 "텍스트 포맷으로 바꿀 계획 없음"이라고 답변 [확인 ⑳]. AI가 편집하는 것은 사실상 불가 |
| **CLI/헤드리스 빌드·테스트** | `--headless`, `--export-release/debug`, `--script`, `--write-movie` [확인 ⑰]. gdUnit4 공식 GitHub Action, JUnit 리포트(v6은 Godot 4.5 이상 필요) [확인 ㉑]. GUT도 사용 가능 | `-batchmode -runTests -testResults` [확인 ㉒]. 6.7: Unity CLI로 "코딩 에이전트가 프로젝트를 직접 조작", Headless Linux Editor를 Docker/CI에서 사용 [확인 ①', ④] | `-ExecCmds="Automation RunTests ..." -NullRHI -unattended`(커뮤니티 패턴), Gauntlet [확인 ㉓]. 빌드가 무겁고 C++ 컴파일 시간이 김 [추정] |
| **에디터 의존도** | 낮음. 에디터 바이너리 자체가 CLI로 동작 | 중간. 씬과 프리팹 작업이 에디터 중심 | 높음. 블루프린트와 에셋이 에디터 중심 |
| **라이선스/비용** | MIT. 로열티와 좌석 비용 없음 [추정: 공지된 라이선스, godotengine.org/license] | Personal은 매출+펀딩 20만 달러까지 무료. 초과 시 Pro 좌석당 연 2,310달러. 2026-01-12부터 Pro/Enterprise 5% 인상 [확인 ㉔]. Runtime Fee는 2024-09-12 게임 고객에 대해 폐지 [확인 ㉕] | 게임은 제품별 평생 총매출 100만 달러 초과분에 5% 로열티. Epic Games Store 매출은 로열티 없음 [확인 ㉖]. Launch Everywhere 조건이면 3.5% [확인 ㉗]. EULA 2026-12-10 개정 [확인 ㉖'] |
| **스토어/콘솔 규정** | 콘솔은 서드파티 포팅사를 통해야 함 [추정: 오픈소스라 콘솔 SDK를 공개 배포할 수 없음] | 콘솔 공식 지원 [추정] | 콘솔 공식 지원 [추정] |
| **커뮤니티(축구류)** | 상업 3D 스포츠 레퍼런스 적음 [추정: 공개 사례가 드묾] | 모바일 축구/스포츠 레퍼런스가 가장 많음 [추정] | 대형 스포츠 타이틀 사례는 있으나 모바일 인디 사례는 적음 [추정] |

출처 번호는 §7을 참고.

### 2.2 가중치 점수표 (**[설계안]**: 가중치와 점수는 팀 판단, 1~5점)

| 기준 | 가중치 | Godot | Unity | Unreal |
|---|---:|---:|---:|---:|
| AI 친화성(텍스트 포맷 + CLI/헤드리스 빌드·테스트) | 25 | 5 | 3.5 | 1 |
| 모바일 export 성숙도·빌드 크기 | 15 | 4 | 5 | 2 |
| 로우폴리 3D 렌더링 적합성 | 10 | 4 | 5 | 3 |
| 물리·결정론 (커스텀 코어 전제라 비중 낮춤) | 10 | 3 | 3 | 3 |
| 애니메이션(리타겟·상태머신) | 10 | 3 | 5 | 5 |
| 터치 입력 | 5 | 3 | 4 | 3 |
| 라이선스·비용 예측 가능성 | 10 | 5 | 4 | 3 |
| 생태계·레퍼런스·인력 | 10 | 3 | 5 | 4 |
| 장기 버전 리스크 | 5 | 3 | 3 | 3 |
| **가중 합계(100점 만점)** | 100 | **85.0** | **83.5** | **53.0** |

- 계산식은 Σ(점수×가중치)/5.
- **민감도**: Godot과 Unity의 차이는 1.5점에 불과하다. "AI 친화성" 가중치를 15로 낮추고 "애니메이션"을 20으로 올리면 Unity가 앞선다. 즉 이번 결정은 사실상 *바이브 코딩을 최우선 제약으로 두는가*에 달려 있다. 이 프로젝트는 그 제약이 전제이므로 Godot이 우세하다.
- Unity 6.7의 Unity CLI(에이전트 조작 지원)는 AI 친화성 격차를 줄이는 요인이다. 다만 내용이 이제 막 공개되어 성숙도를 확인할 수 없어 3.5점으로 두었다 **[추정]**.

---

## 3. 항목 11 — 바이브 코딩(AI 에이전트 주도 개발) 타당성과 한계

### 3.1 작업 유형별 신뢰도

| 영역 | 에이전트 신뢰도 | 이유 / 조건 |
|---|---|---|
| 게임 규칙(오프사이드, 스로인, 코너, 킥오프, 타이머, 스코어) | 높음 | 순수 로직이고 명세와 테스트로 검증할 수 있음 [추정] |
| 선수 AI 상태머신(포지셔닝, 마킹, 패스 선택) | 중상 | 로직은 작성 가능. "재미있는 AI"인지는 지표와 사람 플레이로 판단해야 함 [추정] |
| 볼 물리(커스텀 구체, 바운스, 스핀/커브, 마찰) | 중상 | 수치 명세(반발계수, 감쇠)와 골든 넘버 테스트가 있으면 안정적 [설계안] |
| 유닛/통합 테스트, CI 스크립트 | 높음 | gdUnit4/GUT, `--headless`로 완전 자동화 가능 [확인 ⑰ ㉑] |
| 씬/리소스 파일 편집 | Godot 중상 / Unity 중하 / Unreal 불가 | `.tscn` 텍스트 [확인 ⑱] / YAML GUID 참조 [추정] / 바이너리 [확인 ⑳] |
| UI 레이아웃, HUD | 중 | 코드로 생성할 수 있음. 픽셀 단위 미감은 사람이 검수해야 함 |
| **게임 필(조작 반응, 입력 지연, 가속 곡선)** | 낮음 | 체감은 사람만 판단 가능. 에이전트는 파라미터화와 A/B 빌드 생성까지만 담당 |
| **애니메이션 제작·블렌딩 품질** | 낮음 | 모션 데이터 제작은 DCC(Blender) 작업이 필요. 에이전트는 상태머신 배선과 리타겟 스크립트까지 |
| **비주얼 튜닝(색, 라이팅, 셰이더 룩)** | 낮음~중 | 스크린샷을 이미지로 읽을 수는 있음. 최종 판단은 아트 디렉터가 해야 함 |
| 에디터 전용 워크플로(임포트 설정, 애니메이션 리타겟 GUI) | 낮음 | 가능하면 임포트 스크립트(`.import` 텍스트, EditorScript)로 대체 |
| **iOS 서명·프로비저닝·App Store Connect** | 낮음 | Apple 계정, 인증서, 2FA는 사람이 맡아야 함. CI 시크릿 주입 이후는 자동화 가능 |
| 성능 프로파일링 해석 | 중 | 실기기 측정은 사람과 기기 팜이 필요. 로그와 지표 분석은 에이전트가 수행 |

### 3.2 핵심 리스크

1. **보이지 않는 회귀**: 로직 테스트는 통과했는데 화면이나 감각이 깨지는 경우.
2. **에이전트 간 합의 착시**: Claude와 Codex 두 모델이 같은 오해를 공유할 수 있음. 리뷰를 해도 명세 오류는 잡히지 않음 [추정].
3. **엔진 API 버전 혼동**: Godot 3과 4, Unity 버전별 API를 섞어 쓰는 환각. 버전을 고정하고 문서 링크를 명시해야 함 [추정].
4. **바이너리·에디터 산출물**: 에이전트가 diff를 볼 수 없는 영역에서 리뷰가 공백이 됨.

### 3.3 완화책 (**[설계안]**)

| 완화책 | 내용 |
|---|---|
| **결정론적 시뮬레이션 코어 분리** | 선수, 볼, 규칙, AI를 엔진 노드와 무관한 순수 코드 모듈(`sim/`)로 구성. 입력은 프레임별 InputFrame, 출력은 SimState. 렌더링은 상태를 보간해 표시만 함. 엔진 물리는 쓰지 않고 볼과 선수 충돌은 직접 구현(구체와 평면, 구체와 원기둥 정도면 충분) |
| **고정 틱 + 정수/고정소수점** | 60Hz 고정 틱(원작 약 60Hz와 일치). 좌표와 속도는 정수 고정소수점(예: 1/1024 단위)으로 다뤄 플랫폼 간 float 차이를 제거. 엔진 물리 결정론 미보장 [확인 ⑭ ⑯]에 대한 직접 대응 |
| **리플레이 기반 테스트** | 시드와 입력 로그를 저장하고 N 틱 재생한 뒤 상태 해시를 비교. 버그 재현, 회귀 테스트, 리뷰 근거로 사용 |
| **골든 넘버 테스트** | "킥 파워 X, 각도 Y면 정확히 T 틱 뒤 좌표 (a,b)", "슛 체공시간 범위" 같은 수치를 고정. 튜닝 변경은 골든 파일 갱신 PR로 명시적으로 승인 |
| **자동 게임플레이 지표** | AI 대 AI 1,000경기를 헤드리스로 돌려 평균 득점, 점유율, 슈팅 수, 반칙 수, 골킥 비율 분포를 측정하고 목표 범위를 벗어나면 실패 처리 |
| **스크린샷/영상 비교** | Godot `--write-movie` + `--fixed-fps`로 결정론적 프레임 캡처 [확인 ⑰]. 기준 이미지와의 지각 diff를 측정하고 임계치를 넘으면 사람이 검수 |
| **튜닝 파라미터 외부화** | 게임 필 수치(가속, 회전 속도, 킥 곡선)를 `.tres`/JSON으로 분리. 사람이 플레이하며 조정하고 에이전트는 구조만 유지 |
| **사람 게이트** | ①게임 필 ②아트 룩 ③애니메이션 ④스토어 제출은 사람 승인을 필수로 함 |
| **Codex 리뷰 관점 분리** | Codex에는 diff와 명세만 주고 구현 의도는 주지 않음(독립 판단 유도). 결정론 규칙 위반(float 사용, 엔진 물리 호출, 비고정 delta)을 체크리스트로 제공 |

---

## 4. 항목 15 — 모바일 성능 예산 (**[설계안]**, 실측 전 초기값)

### 4.1 타깃 기기와 프레임

| 등급 | 기준 | 목표 |
|---|---|---|
| 저사양 Android | Vulkan 미지원 또는 불안정 기기 | Compatibility 렌더러, 30fps 고정 옵션 [Godot 권장 근거: 확인 ⑩] |
| 중급 Android / 구형 iPhone | Vulkan/Metal 지원 | Mobile 렌더러, 60fps |
| 상위 기기 | — | 60fps 고정(120Hz는 배터리·발열 때문에 기본 비활성) |

- 시뮬레이션은 항상 60Hz 고정 틱이다. 렌더가 30fps이면 2틱마다 1프레임을 그린다. 게임 결과가 프레임레이트와 무관해야 함.

### 4.2 프레임 예산 (60fps = 16.6ms)

| 항목 | 예산 | 비고 |
|---|---|---|
| 시뮬(22명 AI + 볼 + 규칙) | 2ms 이하 | 정수 연산, 할당 없음 |
| 애니메이션/스키닝 | 3ms 이하 | |
| 렌더 CPU(드로우 제출) | 4ms 이하 | |
| GPU | 10ms 이하 | 발열 여유를 위해 100%를 쓰지 않음 |
| 여유 | 2ms 이상 | GC/OS 스파이크 대비 |

### 4.3 지오메트리·드로우콜 예산 [추정: 일반적인 모바일 가이드라인 수준, 실측으로 확정해야 함]

| 요소 | 예산안 |
|---|---|
| 선수 1명 | 600~1,500 tris(레트로 로우폴리), 본 20~30개, 머티리얼 1개(팀 컬러는 팔레트/셰이더 파라미터) |
| 선수 22명 + 심판 3명 | 스킨드 메시 25개. 드로우콜은 선수당 1(그림자 포함 시 2) |
| LOD | 원거리 선수는 LOD1(약 50% tris), 본 축소. 스타디움은 2단계 |
| 관중 | 3D 모델 대신 텍스처나 빌보드, 애니메이션 UV 스크롤 |
| 경기장 | 잔디 1 머티리얼 + 라인은 데칼 대신 텍스처에 굽기 |
| 그림자 | 선수는 블롭 섀도(원형 텍스처). 실시간 그림자 비활성(원작 룩과도 일치) |
| 총 드로우콜 | 100~150 이하 |
| 총 tris | 화면당 100k 이하 |
| 텍스처 | ASTC(4.8의 ASTC 6x6 활용 가능 [확인 ③]), 아틀라스화 |

- **GPU 스키닝**: Godot의 Mobile 렌더러는 컴퓨트 셰이더 지원이 제한적이어서 래스터 셰이더만 사용한다고 문서에 기재되어 있다 [확인 ㉘]. 스키닝 구현 경로(CPU/버텍스/컴퓨트)는 문서에서 확인하지 못했으므로 **프로토타입에서 25 스킨드 메시를 실측하는 것이 Part 1의 첫 기술 스파이크** [설계안].
- Unity를 선택하는 경우: SRP Batcher가 스킨드 메시와 호환되고 [확인 ㉙], GPU Resident Drawer는 저사양 모바일에서 GPU 부하를 늘릴 수 있다고 공식 문서에 경고가 있음 [확인 ㉙'].
- **레트로 해상도 트릭**: 3D를 낮은 내부 해상도(예: 원작 320x224의 2~3배)로 렌더하고 최근접 업스케일하면 픽셀 셰이딩 비용이 줄고 레트로 룩이 강화된다 [설계안]. Godot의 3D 해상도 스케일링 사용을 검토 [추정: 기능 존재, 4.8 세부 옵션은 미확인].

### 4.4 배터리·발열 [설계안]

- 기본 60fps, 설정에 "배터리 절약(30fps)" 제공. 메뉴 화면은 30fps 이하로 제한.
- 10분 연속 플레이 후 프레임 유지율과 기기 온도를 측정하는 수동 QA 시나리오 운영(에이전트 자동화 불가).
- 4.8에서 Apple 플랫폼 CoreAudio 유휴 시 sleep 처리로 배터리 개선 [확인 ③].

### 4.5 빌드 크기 목표 [설계안]

- Android AAB 다운로드 150MB 이하(Play 기본 제한 내 [추정: Play의 base module 한도, 재확인 필요]), 초기 목표 80MB 이하.
- ARM64 단일 아키텍처, 릴리스 템플릿, 필요하면 `optimize=size_extra` 커스텀 템플릿 [확인 ⑦].

---

## 5. 배포 체크리스트

### 5.1 Android / Google Play

| 항목 | 내용 | 태그 |
|---|---|---|
| Target API | 신규 앱은 Android 16(API 36) 이상. 2026-08-31부터 적용, 연장 신청 시 2026-11-01까지. 기존 앱 업데이트 기준은 문서 간 상충(API 35 대 36)하므로 Play Console 공지를 재확인 | [확인 ㉚] |
| 16KB 페이지 크기 | API 35 이상을 타깃하는 앱은 64비트 기기에서 16KB 페이지를 지원해야 함. 미지원 업데이트는 2027-02-01부터 출시 불가. 네이티브 엔진(.so)이므로 엔진 버전의 대응 여부를 반드시 확인 | [확인 ㉛] |
| AAB + 서명 | AAB 필수 [추정: Play 정책]. Godot은 AAB에 Gradle 빌드 필요. 키스토어는 환경변수 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/USER/PASSWORD`로 주입하고 저장소에 커밋 금지 | [확인 ①] |
| 알려진 이슈 | 디버그 키스토어 환경변수가 설정된 상태에서 릴리스 export가 실패하는 버그 보고(godot #109551) | [확인 ㉜] |
| 개인 계정 테스트 의무 | 2023-11-13 이후 생성한 개인 계정은 12명 이상이 14일 연속 참여하는 비공개 테스트를 거쳐야 프로덕션 신청 가능. 조직 계정은 면제(2차 출처) | [확인 ㉝] |
| Data safety 양식, 콘텐츠 등급(IARC), 개인정보처리방침 URL | 필수 | [추정: Play 정책 일반] |
| 등록비 | 25달러 일회성 | [추정: 이번에 재확인하지 못함] |

### 5.2 iOS / App Store

| 항목 | 내용 | 태그 |
|---|---|---|
| SDK 최소 요건 | 2026년 4월부터 Xcode 26 이상, iOS 26 SDK 이상으로 빌드해야 업로드 가능(시행일은 4/28이라는 보고가 있음) | [확인 ㉞] |
| macOS 필수 | Godot iOS export는 macOS+Xcode에서만 가능하며 Xcode 프로젝트를 생성. 프로비저닝 UUID는 환경변수로 주입 가능 | [확인 ②] |
| 프라이버시 매니페스트 | `PrivacyInfo.xcprivacy`. Required Reason API 사용을 신고하지 않으면 리젝될 수 있음. 서드파티 SDK(광고, 분석)는 각자 매니페스트 필요 | [확인 ㉟] |
| 인증서·프로비저닝 | Distribution 인증서와 App Store 프로파일. 사람이 발급하고 CI 시크릿으로 저장 | [설계안] |
| ATT, 연령 등급, 계정 삭제(계정 기능이 있을 때) | 해당 시 적용 | [추정: App Review 가이드라인 일반] |
| 등록비 | 연 99달러 | [추정: 이번에 재확인하지 못함] |

### 5.3 CI 옵션 (iOS 빌드용 macOS)

| 옵션 | 비용 | 비고 |
|---|---|---|
| GitHub Actions macOS 표준(3~4코어 M1/Intel) | 분당 0.062달러 (Linux 2코어 0.006, Windows 0.010). Free 플랜 포함 분량은 별도 문서 | [확인 ㊱] |
| Codemagic | 개인 계정은 macOS M2 월 500분 무료, 초과 시 M2 분당 0.095달러, M4 0.114달러. 팀은 무료분 없음, 연 3,990달러 무제한 플랜 | [확인 ㊲] |
| 자체 Mac mini 러너 | 초기 하드웨어 비용, 유지보수 필요 | [추정] |

**[설계안] CI 파이프라인**
1. Linux 러너: `godot --headless --import` 후 gdUnit4 테스트, 리플레이·골든 테스트, AI 대 AI 지표 테스트, Android AAB export.
2. macOS 러너(Codemagic 무료분 또는 GHA): iOS export, `xcodebuild` 아카이브, TestFlight 업로드. 태그나 릴리스 브랜치에서만 실행해 macOS 분을 절약.
3. 시크릿(키스토어, Apple API 키)은 CI 시크릿 저장소에만 두고 로그는 마스킹.

### 5.4 IP·컴플라이언스 메모 [설계안]
- "Tecmo", "World Cup", FIFA 및 실존 선수·구단·국가대표 엠블럼 사용은 금지(오리지널 IP). 스토어 메타데이터에도 원작명을 쓰지 않는다. 법무 검토는 별도 항목으로 둔다.

---

## 6. 권고안 (**Recommendation — 확정 아님**)

**권고: Godot 4.8(패치 버전 고정) + 엔진과 분리한 결정론적 시뮬레이션 코어 + GDScript(정적 타입) 기본.**

근거:
1. **AI 친화성 최상**: 씬과 리소스가 텍스트(`.tscn/.tres`) [확인 ⑱]이고, 에디터 바이너리 하나로 헤드리스 import, 테스트, export, 영상 캡처까지 처리 [확인 ⑰]. Claude Code가 만들고 Codex가 리뷰하는 흐름에서 diff를 볼 수 없는 영역이 가장 작다.
2. **요구 사양 적합**: 로우폴리 레트로 3D, 22명, 단순 경기장은 Godot Mobile/Compatibility 렌더러의 범위 안에 있다 [추정, 스파이크로 검증].
3. **비용·라이선스 리스크 0**: MIT. Unity는 Runtime Fee 사태(2023~2024) 이력이 있고 [확인 ㉕] 매년 가격 변동이 있다 [확인 ㉔].
4. **엔진 물리 비의존 설계**: 어느 엔진의 물리도 크로스플랫폼 결정론을 보장하지 않는다 [확인 ⑭ ⑯]. 따라서 커스텀 코어가 필수이고, 엔진 물리의 우열은 결정 요인이 아니다.

약점과 대응:
- 애니메이션 툴링이 약함. Blender에서 리타겟하고 Godot은 재생과 상태머신만 담당.
- 3D 스포츠 상용 레퍼런스가 적음. Part 1 초반에 **기술 스파이크 3종**(① 스킨드 메시 25개 저사양 Android 실측 ② iOS CI 서명 파이프라인 end-to-end ③ 고정소수점 볼 물리 골든 테스트)으로 조기 검증.
- C#(.NET) 모바일 export 성숙도는 이번에 확인하지 못했다 **[추정: 확인 필요]**. 그래서 기본 언어는 GDScript로 둔다.

**전환 트리거(Unity로 피벗하는 조건)** [설계안]: 스파이크 ①에서 저사양 30fps 미달이고 최적화로도 해결되지 않을 때, 또는 애니메이션 품질 요구가 Godot 툴링으로 감당되지 않을 때. 시뮬레이션 코어를 분리해 두었으므로 피벗 비용은 렌더·입력·애니메이션 레이어로 한정된다. Unity를 쓴다면 6.7 LTS로 시작할지 Unity 7을 기다릴지 별도로 판단해야 한다 [확인 ①'].

**Unreal은 제외 권고**: 바이너리 에셋 [확인 ⑳], 모바일 빌드 크기 [확인 ⑤], 이번 게임 규모에 비해 과한 사양.

---

## 7. 출처 (접속일 2026-12-15)

| # | 내용 | URL | 출처 날짜 |
|---|---|---|---|
| ① | Godot Android export, AAB/Gradle, 키스토어 환경변수 | https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html | 4.8 문서 |
| ①' | Unity 6.7 LTS 발표(Unity CLI, Unity 7 일정) | https://unity.com/blog/unity-6.7-lts-is-now-available | 2026-12-09 |
| ② | Godot iOS export(macOS+Xcode 필수) | https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html | 4.8 문서 |
| ③ | Godot 4.8 릴리스 노트 | https://godotengine.org/releases/4.8/ , https://godotengine.org/blog/release | 2026-12-10 |
| ④ | New in Unity 6.7 | https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity67 | 6.7 문서 |
| ⑤ | UE Android 바이너리 크기 축소 문서, 포럼 실측 | https://dev.epicgames.com/documentation/unreal-engine/reducing-android-binary-size-in-unreal-engine-projects , https://forums.unrealengine.com/t/what-is-the-minimum-size-one-can-achieve-for-android-apk/296898 | 문서 미표기 / 포럼(UE4 시기) |
| ⑥ | Godot 4 APK 크기 포럼 | https://forum.godotengine.org/t/game-size-too-big-compared-to-apk/39416 | 포럼 |
| ⑦ | Godot 빌드 크기 최적화 | https://docs.godotengine.org/en/stable/engine_details/development/compiling/optimizing_for_size.html | stable |
| ⑧ | Unity 6 libil2cpp/APK 크기 포럼 | https://discussions.unity.com/t/libil2cpp-so-is-too-big/1603857 , https://discussions.unity.com/t/android-the-package-size-increased-by-10-when-using-unity-6/1539185 | 포럼 |
| ⑨ | Unity iOS 플레이어 크기 최적화 | https://docs.unity3d.com/Manual/iphone-playerSizeOptimization.html | 6.6 문서 |
| ⑩ | Godot 렌더러 개요 | https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html | 4.8 문서 |
| ⑪ | Unity 6.5 (URP 집중, HDRP 유지보수) | https://www.cgchannel.com/2026/06/unity-releases-unity-6-5-discover-5-key-features-for-cg-artists/ , https://unity.com/kr/releases/editor/whats-new/6000.5.0f1 | 2026-06 |
| ⑫ | UE 5.7 릴리스 노트(모바일 Substrate) | https://dev.epicgames.com/documentation/unreal-engine/unreal-engine-5-7-release-notes | 2025-11-12 |
| ⑫' | UE 5.8 발표 | https://www.unrealengine.com/news/unreal-engine-5-8-is-now-available | 2026-06-23 |
| ⑬ | Godot 4.6: Jolt 기본 | https://godotengine.org/releases/4.6/ , https://docs.godotengine.org/en/4.6/tutorials/physics/using_jolt_physics.html | 2026-01-26 |
| ⑭ | Godot Jolt 결정론 면책 | https://github.com/godot-jolt/godot-jolt | README |
| ⑮ | Godot Rapier 결정론 | https://godot.rapier.rs/docs/documentation/determinism | 서드파티 |
| ⑯ | Unity 물리 결정론(공식 솔루션 페이지 + 포럼) | https://unity.com/solutions/programming-physics , https://discussions.unity.com/t/state-of-determinism-in-unity/867770 | — |
| ⑰ | Godot 커맨드라인 튜토리얼 | https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html | 4.8 문서 |
| ⑱ | TSCN 파일 포맷 | https://docs.godotengine.org/en/stable/engine_details/file_formats/tscn.html | 4.8 문서 |
| ⑲ | Unity Editor 설정(Force Text 기본), 텍스트 씬 포맷 | https://docs.unity.com/en-us/engine/current/manual/unity-editor/editor-settings-reference/comp-manager-group/class-editor-manager , https://docs.unity.com/en-us/engine/6000.7/manual/working-with-scenes/text-scene-format | 현행 |
| ⑳ | Unreal 바이너리 에셋 | https://forums.unrealengine.com/t/feedback-why-are-development-assets-stored-in-a-binary-format/275197 , https://www.unrealengine.com/blog/diffing-unreal-assets | 포럼 / 2014 |
| ㉑ | gdUnit4 Action / CLI | https://github.com/MikeSchulze/gdUnit4-action , https://mikeschulze.github.io/gdUnit4/latest | v6.0.0 |
| ㉒ | Unity 테스트 커맨드라인 실행 | https://docs.unity.com/en-us/engine/6000.3/manual/programming-environment/test-framework-introduction/running-tests/run-tests-from-command-line | 6.3 문서 |
| ㉓ | UE 자동화 테스트 CLI / Gauntlet | https://forums.unrealengine.com/t/run-automated-testing-from-command-line/294995 , https://dev.epicgames.com/documentation/unreal-engine/running-gauntlet-tests-in-unreal-engine | 포럼 / 문서 |
| ㉔ | Unity 가격 변경 | https://unity.com/products/pricing-updates | 2026 |
| ㉕ | Unity Runtime Fee 폐지 | https://unity.com/blog/unity-is-canceling-the-runtime-fee | 2024-09-12 |
| ㉖ | Unreal 라이선스 | https://www.unrealengine.com/license | 현행 |
| ㉖' | Unreal EULA | https://www.unrealengine.com/eula/unrealengine | 2026-12-10 개정 |
| ㉗ | Unreal 로열티 리포팅 / Launch Everywhere | https://www.unrealengine.com/news/unreal-engines-improved-royalty-reporting-system | 2025-03-25 |
| ㉘ | Godot 내부 렌더링 아키텍처 | https://docs.godotengine.org/en/stable/engine_details/architecture/internal_rendering_architecture.html | 4.8 문서 |
| ㉙ | Unity SRP Batcher 호환성 | https://docs.unity3d.com/Manual/SRPBatcher-Incompatible.html | 6.3 문서 |
| ㉙' | Unity GPU Resident Drawer 성능 | https://docs.unity3d.com/Manual/urp/gpu-resident-drawer-performance.html | 6.6 문서 |
| ㉚ | Google Play target API 요건 | https://support.google.com/googleplay/android-developer/answer/11926878 , https://developer.android.com/google/play/requirements/target-sdk | 현행 |
| ㉛ | 16KB 페이지 크기 | https://developer.android.com/guide/practices/page-sizes | 현행(2025-05 블로그의 2025-11-01 일정은 대체됨) |
| ㉜ | Godot 이슈 #109551 | https://github.com/godotengine/godot/issues/109551 | — |
| ㉝ | Play 신규 개인 계정 테스트 요건 | https://support.google.com/googleplay/android-developer/answer/14151465 | 현행 |
| ㉞ | Apple SDK 최소 요건 | https://developer.apple.com/news/upcoming-requirements/?id=04282026a , https://developer.apple.com/news/upcoming-requirements/ | 2026-04 |
| ㉟ | Apple 프라이버시 매니페스트 | https://developer.apple.com/documentation/bundleresources/privacy-manifest-files | 현행 |
| ㊱ | GitHub Actions 러너 가격 | https://docs.github.com/en/billing/reference/actions-runner-pricing | 날짜 미표기 |
| ㊲ | Codemagic 가격 | https://docs.codemagic.io/billing/pricing/ | 현행 |

### 미확인·후속 확인 필요 목록
- Godot 4.8 C#(.NET) Android/iOS export 지원 상태
- Godot Mobile/Compatibility 렌더러의 스키닝 구현 경로와 25 스킨드 메시 실측
- Godot·Unity 엔진 바이너리의 16KB 페이지 정렬 대응 버전
- Play 기존 앱 업데이트의 target API 기준(35 대 36) 상충
- Apple/Google 등록비 현행 금액, Play AAB base module 크기 한도
- Unity CLI(6.7)의 테스트·빌드 자동화 범위와 성숙도
