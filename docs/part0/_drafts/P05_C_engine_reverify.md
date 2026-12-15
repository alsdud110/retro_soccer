# P05-C. 엔진 재검증 — Godot 잠정 승인 공식 문서 재확인

- 작성: 테크니컬 디렉터 / 작성일 2026-12-15 / 모든 URL 접속일 2026-12-15
- 대상: `PART_0_ENGINE_COMPARISON.md`, `PART_0_TECHNICAL_FEASIBILITY.md`, `_drafts/C_engine_feasibility.md`, `_drafts/Z_cross_review.md`
- 태그 규칙
  - **[확인-공식](URL)**: 엔진·플랫폼 공식 문서, 공식 블로그, 공식 이슈 트래커, 공식 소스 저장소(태그 `4.8-stable`)
  - **[확인-커뮤니티](URL)**: 포럼, 개인 블로그, 서드파티 저장소, 강연 자료
  - **[추정]**: 근거가 있는 추론 / **[설계안]**: 팀 제안 / **[미확인]**: 확인 시도 실패
- 코드와 프로젝트는 만들지 않았다. 소스 확인은 GitHub raw 파일을 읽기만 했다.

---

## 0. 요약

| # | 항목 | 결론 | 기존 문서 대비 |
|---|---|---|---|
| 1 | 최신 안정 버전 | **Godot 4.8 stable (2026-12-10)**. 4.8.x 패치는 아직 없음. 4.7 완전 지원, 4.6 부분 지원 | 일치. 지원 정책(LTS 없음)이 새로 확인됨 |
| 2 | 16KB 페이지 | **Godot 4.5부터 기본 지원**(NDK r28). 4.8 템플릿은 NDK r29. 차단 항목은 **해소**. 남은 위험은 서드파티 .so와 .NET 부산물 | 차단 항목 → **조건부 해소**(실빌드 검사 1회로 종결) |
| 3 | target API 36 | 4.8 Gradle 템플릿 기본값 **compileSdk 36 / targetSdk 36 / minSdk 24** | 차단 없음 |
| 4 | iOS | 기본 드라이버 **Metal 네이티브**(MoltenVK는 선택). 최소 iOS 기본 15.0. **PrivacyInfo.xcprivacy를 export 옵션으로 생성**. Xcode 26 요건은 사용자 Xcode로 빌드하므로 충족 가능 [추정] | 프라이버시 매니페스트 처리 경로 확인 |
| 5 | 렌더링 | **스키닝은 GPU**: Mobile 렌더러는 컴퓨트 셰이더, Compatibility는 트랜스폼 피드백. 3D 스케일링에 **Nearest 모드** 있음 | "스키닝 경로 미확인" 해소. 단 **Compatibility 스키닝 성능 이슈(#88954, 미해결)** 발견 |
| 6 | 22명 애니메이션 | 공식 벤치마크 없음. 커뮤니티 보고는 "AnimationTree가 비싸다", "OpenGL 스키닝이 느리다" | **저사양 30fps = Compatibility 폴백** 전략은 재검토 필요 |
| 7 | 결정론 | GDScript `float`=64비트 double, `int`=64비트 wrap. 엔진은 clang 기본 `-ffp-contract=on`으로 빌드됨(FMA 융합 허용). 정수 고정소수점 코어 방침 유지가 맞음 | 설계 유지, 테스트 범위 구체화 |
| 8 | Unity 대체 | 6.7 LTS(2026-12-09, 2년). 16KB는 6000.0.38f1+부터. Godot C#은 Android/iOS **여전히 experimental** | 엔진 독립 C# 코어 안은 Godot 쪽 리스크로 비추천 |
| 9 | 판단 | **조건부 유지**. PART 1 스파이크 S1을 "Mobile vs Compatibility 스키닝 실측"으로 재설계, S4(16KB 빌드 검사) 추가 | — |

---

## 1. Godot 최신 정식 안정 버전

| 확인 사항 | 내용 | 태그 |
|---|---|---|
| 최신 stable | 다운로드 페이지가 **4.8**, 날짜 "10 December 2026", 다운로드 링크 `flavor=stable` 표기. .NET 빌드도 4.8 | [확인-공식](https://godotengine.org/download/windows/) |
| 릴리스 블로그 | "Godot 4.8 – Putting all the pieces together", 2026-12-10 | [확인-공식](https://godotengine.org/blog/release/) |
| 최신 패치 4.8.x | 2026-12-15 현재 **4.8.1 없음**. 릴리스 블로그 최상단이 4.8 | [확인-공식](https://godotengine.org/blog/release/) |
| 이전 브랜치 패치 | 4.7.2(2026-08-18), 4.7.1(2026-07-14), 4.6.3(2026-05-20), 4.5.2(2026-03-19), 3.6.3(2026-08-22) | [확인-공식](https://godotengine.org/blog/release/) |
| 사전 릴리스와 구분 | 4.8은 dev1~dev7 → beta1~beta5 → rc3까지 거쳐 stable이 됨. 4.8 RC 3 글은 "imminent stable release" 직전 스냅샷 | [확인-공식](https://godotengine.org/article/release-candidate-godot-4-8-rc-3) |
| 지원 정책 | 4.9(master) 개발 중, 2027 Q2/Q3 예상. **4.8·4.7 완전 지원**, **4.6 부분 지원**(보안·플랫폼만), 4.5 이하 EOL. "we do not provide long-term support (LTS) releases". 마이너 릴리스는 연 2~3회 | [확인-공식](https://docs.godotengine.org/en/stable/about/release_policy.html) |

**함의** [설계안]
- 4.8 고정은 타당하다. 다만 LTS가 없으므로 4.9 출시(2027 중반 예상) 뒤 4.8은 부분 지원으로 내려간다. 교차검토 R6의 "연 1회 계획 업그레이드"가 필수 운영 원칙이 된다.
- 4.8.0은 출시 5일 차다. 4.7 사례(출시 약 4주 뒤 4.7.1)를 보면 4.8.1을 기다렸다가 고정하는 편이 안전하다 [추정]. PART 1 스파이크는 4.8.0으로 시작하고, 프로덕션은 4.8.1 이상으로 고정한다.

---

## 2. Android 16KB 메모리 페이지 호환성

### 2.1 Google 공식 요건 [확인-공식](https://developer.android.com/guide/practices/page-sizes)
- "all apps targeting Android 15 (API level 35) and higher must support 16 KB memory page sizes on 64-bit devices on Google Play. Starting February 1, 2027, if your app updates don't support 16 KB memory page sizes, you won't be able to release these updates."
- 지원 조건은 두 가지다.
  1. **ELF LOAD 세그먼트 16KB 정렬**. NDK r28 이상은 기본 16KB 정렬. r27 이하는 `-Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384` 필요.
  2. **비압축 .so의 zip 16KB 정렬**. AGP 8.5.1 이상 권장. 그 미만이면 `useLegacyPackaging true`(압축)로 우회.
- 추가 점검: `GNU_RELRO` 끝 주소 정렬. r27 이하로 빌드한 .so에서 SIGSEGV 원인이 됨.
- 프리빌트 .so(서드파티 SDK)는 "must also recompile them in the same way".

### 2.2 Godot 측 지원 시점
| 사실 | 내용 | 태그 |
|---|---|---|
| 지원 PR | #106358 "[Android] Add support for 16 KB page sizes, update to NDK r28b". 2025-05-15 master 병합, 마일스톤 **4.5**. "automatically adds support for 16kib page to the Godot Android shared libraries". Google 스크립트로 정렬 검증 | [확인-공식](https://github.com/godotengine/godot/pull/106358) |
| 4.5 릴리스 노트 | "Godot 4.5 supports this feature out of the box." .NET 사용 시 "NET 9 (or higher) is required for 16KB page support." | [확인-공식](https://godotengine.org/releases/4.5/) |
| 4.4 백포트 | #110926 "[4.4] Android version bumps and page size update", 2025-09-26 병합 | [확인-공식](https://github.com/godotengine/godot/pull/106358) (관련 PR 목록) |
| 원 이슈 | #106313: 4.3의 `libgodot_android.so`, `libc++_shared.so`가 정렬되지 않았다는 Play 경고 | [확인-공식](https://github.com/godotengine/godot/issues/106313) |
| **4.8 템플릿 값** | `platform/android/java/app/config.gradle`(태그 4.8-stable): `ndkVersion '29.0.14206865'`, `androidGradlePlugin '8.13.2'`, `buildTools '36.1.0'` → NDK r28+·AGP 8.5.1+ 조건 모두 충족 | [확인-공식](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/android/java/app/config.gradle) |
| 압축 패키징 기본값 | 같은 파일 `shouldUseLegacyPackaging`: `compress_native_libraries` 옵션이 없으면 **minSdk ≤ 29일 때 압축(legacy), 30 이상이면 비압축**. 주석: "Use legacy packaging for compatibility with device running api <= 29"(#108842) | [확인-공식](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/android/java/app/config.gradle) |
| 4.8 문서 SDK 안내 | build-tools 36.1.0, platform android-36, NDK 29.0.14206865, JDK 17 권장. 4.8부터 에디터가 Android/Java SDK 자동 설정 | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) |
| 4.6~4.8 관련 이슈 | 공식 트래커에서 4.6·4.7·4.8 엔진 .so 16KB 미정렬 이슈를 찾지 못함 | [미확인](검색 범위 한정, 부재 증명 아님) |

### 2.3 주의점
| 위험 | 내용 | 태그 |
|---|---|---|
| .NET 부산물 | 4.6.2/4.6.3 Mono 프로젝트 AAB에 `libInstrumentationEngine.so`, `libCoverageInstrumentationMethod.so`(MS 코드 커버리지)가 섞여 미정렬로 플래그됨. 원인은 gdUnit4 analyzer·Microsoft.CodeCoverage 패키지. `PrivateAssets=all` 등으로 해결 | [확인-커뮤니티](https://forum.godotengine.org/t/release-aab-violates-android-15-16kb-page-alignment-requirement-4-6-2/140036) |
| GDExtension·플러그인 .so | 서드파티 네이티브 .so는 각자 NDK r28+ 재빌드 필요. Godot이 보장하지 않음. Google 문서 "Check SDKs for 16 KB support" | [확인-공식](https://developer.android.com/guide/practices/page-sizes) |
| Java/Kotlin 전용 플러그인 | 결제·Play Games 플러그인처럼 .so가 없으면 영향 없음 ("If your app only uses code written in the Java programming language or in Kotlin... already supports 16 KB") | [확인-공식](https://developer.android.com/guide/practices/page-sizes). 개별 플러그인의 .so 포함 여부는 [미확인] |
| 커스텀 빌드 템플릿 재생성 | 4.8에서 Gradle 빌드 디렉터리를 자동 관리하며 무효 시 재생성 | [확인-공식](https://godotengine.org/releases/4.8/) |
| 압축 패키징과 설치 용량 | minSdk 24(기본)면 압축 패키징이 기본. ELF 정렬만 맞으면 16KB 기기에서 동작하나 설치 용량이 커짐(Google 경고) | [확인-공식](https://developer.android.com/guide/practices/page-sizes) + [추정: Godot 기본값과의 조합 해석] |

### 2.4 검증 방법 (Google 공식 안내) [확인-공식](https://developer.android.com/guide/practices/page-sizes)
1. APK Analyzer(Android Studio) **Alignment** 열 확인. RELRO 정렬도 표시.
2. `check_elf_alignment.sh APK_NAME.apk` → 모든 arm64-v8a .so가 `ALIGNED`.
3. `llvm-objdump -p X.so | grep LOAD` → `align 2**14` 이상. `llvm-readelf -Wl`로 `GNU_RELRO` 확인.
4. `zipalign -v -c -P 16 4 APK_NAME.apk` → "Verification successful" (build-tools 35.0.0+).
5. AAB는 `bundletool dump config --bundle=<aab> | grep alignment` → `PAGE_ALIGNMENT_16K`.
6. 실행 시험: 16KB 에뮬레이터 이미지 또는 Pixel 8 이후 기기의 "Boot with 16KB page size" 개발자 옵션. `adb shell getconf PAGE_SIZE` = `16384`. Android 17에서는 `bionic.linker.16kb.app_compat.enabled fatal`로 미정렬 바이너리 즉시 중단 가능.

**판정**: 기존 "차단 항목"은 공식 근거로 **해소**. 단 **우리 AAB 실물 검사(S4)** 를 CI 게이트로 둔다 [설계안].

---

## 3. Google Play target API 36

| 사실 | 내용 | 태그 |
|---|---|---|
| Play 요건 | 2026-08-31부터 "New apps and app updates must target Android 16 (API level 36) or higher", 연장 2026-11-01. 기존 앱 노출 유지는 API 35 | [확인-공식](https://developer.android.com/google/play/requirements/target-sdk) |
| 차기 요건(API 37) | 공식 페이지에 2027년 요건은 아직 없음 | [미확인] 연례 패턴상 2027-08 전후 API 37 [추정] |
| Godot 4.8 기본값 | `compileSdk 36`, `targetSdk 36`, `minSdk 24`, Java 17, Kotlin 2.1.21 | [확인-공식](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/android/java/app/config.gradle) |
| 변경 방법 | export 프리셋의 `gradle_build/min_sdk`, `gradle_build/target_sdk`(Gradle 빌드 시 사용). Gradle은 이 값을 `export_version_min_sdk`/`export_version_target_sdk` 프로퍼티로 받고, 비어 있으면 템플릿 기본값을 씀 | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_editorexportplatformandroid.html), [소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/android/java/app/config.gradle) |
| AAB | AAB는 `gradle_build/use_gradle_build` 필요. Google의 Godot 가이드도 동일 | [확인-공식](https://developer.android.com/games/engines/godot/godot-export) |
| 서명 | `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/USER/PASSWORD` 환경변수. "the keystore password and the key password currently have to be the same" | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) |

**주의** [설계안]
- `compileSdk`는 템플릿에 고정되어 있다. API 37로 올리려면 커스텀 빌드 템플릿의 `config.gradle` 수정 또는 엔진 업그레이드가 필요하다 [추정]. 연 1회 업그레이드 정책과 맞물린다.
- `export_presets.cfg`에 키스토어 정보가 저장된다(Google 문서 경고). 저장소에서 제외하고 CI 시크릿으로 주입한다.

---

## 4. iOS 빌드·배포

| 사실 | 내용 | 태그 |
|---|---|---|
| macOS·Xcode 필수 | "You must export for iOS from a computer running macOS with Xcode installed." 결과물은 Xcode 프로젝트 | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) |
| Godot이 요구하는 Xcode 버전 | export 문서·iOS 컴파일 문서 모두 **버전 명시 없음** | [미확인](https://docs.godotengine.org/en/stable/engine_details/development/compiling/compiling_for_ios.html) |
| App Store SDK 요건 | 2026-04-28부터 "built with Xcode 26 or later using an SDK for iOS 26". 2026-09-09부터 "must target iOS 13 or later". 2027년 요건은 아직 공지 없음 | [확인-공식](https://developer.apple.com/news/upcoming-requirements/) |
| Xcode 26 충족 방식 | Godot은 Xcode 프로젝트를 만들고 최종 빌드·아카이브는 사용자의 Xcode가 한다. CI 러너에 Xcode 26을 쓰면 요건 충족 | [추정] (Godot 문서에 명시 없음) |
| 최소 iOS | export 옵션 `application/min_ios_version` 기본값 **15.0**(`get_minimum_deployment_target()`), 엔진 빌드 플래그 `-miphoneos-version-min=15.0` | [확인-공식 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/ios/export/export_plugin.h) |
| Metal / MoltenVK | 프로젝트 설정 `rendering/rendering_device/driver.ios` 기본 **"metal"**: "metal (default), Metal from native drivers", "vulkan, Vulkan over Metal via MoltenVK". Mobile/Forward+ + Metal이면 "Metal renderer require iOS 14+" 검사 | [확인-공식 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/ProjectSettings.xml), [export 검사](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/ios/export/export_plugin.cpp) |
| 시뮬레이터 | "The iOS simulator only supports the Compatibility renderer." → Mobile 렌더러 검증은 실기기 필수 | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) |
| 프라이버시 매니페스트 | export 옵션 `privacy/*`(Required Reason API 5종: file timestamp, system boot time, disk space, active keyboards, user defaults / 수집 데이터 35개 범주 / tracking)로 **`PrivacyInfo.xcprivacy`를 생성** | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_editorexportplatformios.html), [소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/editor/export/editor_export_platform_apple_embedded.cpp) |
| Required Reason API 의무 | 2024-05-01부터 서드파티 SDK 포함 승인된 사유 기재 필수 | [확인-공식](https://developer.apple.com/news/upcoming-requirements/) |
| 프로비저닝 | `GODOT_IOS_PROVISIONING_PROFILE_UUID_DEBUG/RELEASE` 환경변수 | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) |
| 4.8 변경 | .gdip에 SPM 의존성 정확 버전 고정, CoreAudio 유휴 sleep | [확인-공식](https://godotengine.org/releases/4.8/) |
| 디바이스 제한 옵션 | `capabilities/performance_a12`(A12 이상), `performance_gaming_tier`(A17 Pro 이상) | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_editorexportplatformios.html) |

**함의** [설계안]
- 엔진이 Required Reason API를 쓰는지(어느 사유를 켜야 하는지)는 Godot 문서에 정리가 없다 [미확인]. S2(TestFlight)에서 App Store Connect 업로드 경고로 확인한다.
- 최소 iOS는 15.0 유지(엔진 하한). Metal 드라이버 사용 시 iOS 14+ 검사만 있으므로 문제 없음.

---

## 5. 모바일 3D 렌더링 성능

### 5.1 렌더러 차이 [확인-공식](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
| 항목 | Mobile | Compatibility |
|---|---|---|
| 기본 사용처 | "Used by default on mobile platforms" | 웹 기본. "supports the widest range of hardware" |
| API | Vulkan / D3D12 / Metal | OpenGL 3.3 / ES 3.0 |
| 비용 특성 | "Medium base cost, and medium scaling cost" | "Low base cost, but high scaling cost" |
| 구형 기기 | "Yes, but slower than Compatibility" | 권장 |
| 컴퓨트 셰이더 | "Supported, but comes with a performance penalty on older devices" | 미지원 |
| 조명 한도 | 메시당 Omni 8 + Spot 8, 뷰당 256 | 메시당 8(조정 가능) |
| HDR | 제한적(R10G10B10A2) | 없음(sRGB 저장) |
| 폴백 | `rendering/rendering_device/fallback_to_opengl3` 기본 true: RD 드라이버 미지원 시 OpenGL 3으로 폴백 | — |

출처 보강: 내부 아키텍처 문서는 Mobile 렌더러가 "purely uses raster-based shaders"라고 적는다 [확인-공식](https://docs.godotengine.org/en/stable/engine_details/architecture/internal_rendering_architecture.html). 이는 **장면 렌더링 패스**에 대한 서술이다. 스키닝은 아래처럼 별도 컴퓨트 패스로 처리한다.

### 5.2 스키닝 처리 방식 (공식 소스, 태그 4.8-stable)
| 렌더러 | 방식 | 근거 |
|---|---|---|
| Forward+ / **Mobile**(RenderingDevice 공통) | **GPU 컴퓨트 셰이더 스키닝**. `MeshStorage`가 `skeleton.glsl`로 `compute_pipeline_create`, 매 프레임 dirty 메시 인스턴스를 `compute_list_dispatch_threads`로 처리. 블렌드 셰이프도 같은 패스 | [확인-공식 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_rd/storage_rd/mesh_storage.cpp), [셰이더](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_rd/shaders/skeleton.glsl) |
| **Compatibility**(GLES3) | **GPU 트랜스폼 피드백 스키닝**. `drivers/gles3/shaders/skeleton.glsl` 정점 셰이더 + `glBeginTransformFeedback` | [확인-공식 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/drivers/gles3/storage/mesh_storage.cpp) |
| 본 포즈 계산 | `Skeleton3D`·`AnimationMixer`는 CPU에서 계산 후 RenderingServer로 전달 [추정: 엔진 구조, 아래 메인테이너 코멘트와 일치] | — |

### 5.3 기존 문서와 충돌하는 발견 — **Compatibility 스키닝 성능 이슈**
- 공식 이슈 **#88954 "`Skeleton3D` Animation performance is terrible on OpenGL"**: 상태 **Open**, 라벨 bug·confirmed·performance. [확인-공식](https://github.com/godotengine/godot/issues/88954)
  - 원 보고(4.2.1, Windows i9-14900K + RTX 4090): 기본 애니메이션 스켈레톤 약 100개, OpenGL 20fps 미만 vs Vulkan 100fps 이상. [확인-커뮤니티: 이슈 본문 보고]
  - 4.4.1 stable(M4 Max)에서 재현 확인(메인테이너 Calinou). Android(Xiaomi Mi 10T Pro) 디버그 빌드 약 28fps 보고(개체 수 미기재). [확인-커뮤니티]
  - 메인테이너 TokageItLab: 병목은 애니메이션 재생이 아니라 RenderingServer를 통한 스킨 변형. Calinou: 수정이 "nontrivial", OpenGL은 메인 스레드에 묶임. 우회책으로 애니메이션 업데이트 분산, 원거리 일시정지, 임포스터 제시. [확인-공식]
- **영향**: 기존 문서의 "저사양 = Compatibility 렌더러 + 30fps 폴백"(`C_engine_feasibility.md` §4.1)은 스킨드 메시 25개 조건에서 **오히려 느릴 수 있다**. 저사양 폴백 경로를 스파이크로 직접 실측해야 한다.

### 5.4 MultiMesh·오클루전·해상도 스케일링
| 기능 | 공식 내용 | 우리 적용 | 태그 |
|---|---|---|---|
| MultiMesh | 한 메시를 한 드로우콜로 대량 인스턴싱. 전체가 하나로 컬링되므로 `custom_aabb` 권장. 블렌드 셰이프는 무시. **인스턴스별 스켈레톤 스키닝 지원 언급 없음** | 관중·깃발·잔디 장식. 선수에는 VAT와 결합할 때만 | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_multimesh.html) |
| 오클루전 컬링 | CPU에서 저해상도 버퍼 래스터(Embree). 동적 오클루더 미지원. 모든 드라이버·렌더러에서 동일 동작 | 경기장은 개방 공간이라 효과 작음 → 미사용 [추정] | [확인-공식](https://docs.godotengine.org/en/stable/engine_details/architecture/internal_rendering_architecture.html) |
| 3D 스케일링 | Bilinear(모든 렌더러), FSR1/FSR2(Forward+만), MetalFX Spatial/Temporal, **`SCALING_3D_MODE_NEAREST`**: "looks crisper than bilinear and has no additional rendering cost", 1/2·1/3 같은 정수 분수 배율 권장 | 레트로 내부 해상도 후보(a)/(b)에 바로 적용 가능 | [확인-공식 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/Viewport.xml), [튜토리얼](https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html) |
| Nearest의 렌더러별 지원 | 클래스 레퍼런스에 렌더러 제한 문구 없음. 해상도 스케일링 튜토리얼은 Nearest를 아직 다루지 않음 | 스파이크에서 Mobile·Compatibility 둘 다 확인 | [미확인] |
| 애니메이션 비용 | "Animation and vertex animation such as skinning and morphing can be very expensive on some platforms", "reduce the animation rate for distant or occluded meshes" | §6 최적화 근거 | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) |
| ASTC 6x6 | 4.8에서 추가, 품질 자동 선택 휴리스틱 | 텍스처 예산 | [확인-공식](https://godotengine.org/releases/4.8/) |
| Android 드라이버 안정성 | 2026-04 공식 블로그: 깨진 GPU 드라이버 우회로 두 게임 크래시율 약 4% → 1% 미만. Android 기기 "more than 12,000" | 기기 매트릭스 필요성 근거 | [확인-공식](https://godotengine.org/article/godot-mobile-update-apr-2026/) |

---

## 6. 22명 선수 + 애니메이션 처리 성능

### 6.1 공식 벤치마크
- Godot 공식 문서·블로그에서 "N개 스킨드 캐릭터 @ 기기 X = Y fps" 형태의 벤치마크를 찾지 못했다. **[미확인]**
- 공식 문서가 주는 것은 정성적 지침뿐이다(§5.4 애니메이션 비용).

### 6.2 커뮤니티 실측 (기기와 조건을 명시, 전부 [확인-커뮤니티])
| 보고 | 버전·렌더러 | 기기 | 수치 | 출처 |
|---|---|---|---|---|
| 애니메이션 스켈레톤 약 100개 | 4.2.1, OpenGL vs Vulkan | i9-14900K + RTX 4090 | OpenGL 20fps 미만 / Vulkan 100fps 이상 / OpenGL 애니메이션 끔 약 120fps | [#88954](https://github.com/godotengine/godot/issues/88954) |
| 같은 이슈 Android | 4.x, OpenGL | Xiaomi Mi 10T Pro | 약 28fps(개체 수 미기재) | [#88954](https://github.com/godotengine/godot/issues/88954) |
| RTS 유닛 약 300개 | 4.2, 렌더러 미기재 | Ryzen 5 2400G 내장 GPU | 36fps. AnimationPlayer만 사용(AnimationTree 없음), 물리 없음 | [포럼 2026-01-03](https://forum.godotengine.org/t/performance-of-crowds-of-animated-rigged-characters-in-3d/130409) |
| 같은 작성자 | 4.2~4.3 | 미기재 | 화면 동시 50개+, 원거리·화면 밖 AnimationPlayer 비활성화로 200개+ | 같은 글 |
| 적 10개에서 60fps 한계 | 4.3 stable | 미기재 | 원인이 **AnimationTree**("super expensive"), 제거하니 해소 | [포럼 2025-03](https://forum.godotengine.org/t/skeletons-lagging-game-even-not-actively-simulated/103690) |

**해석** [추정]
- 25개는 데스크톱 보고 범위(50~300)보다 적지만 **모바일 CPU는 몇 배 느리고**, 보고마다 조건이 달라 외삽할 수 없다.
- 반복해서 나오는 병목 후보는 (1) AnimationTree 평가 비용(CPU), (2) Compatibility/OpenGL의 스킨 변형 경로다. 둘 다 우리 설계로 피할 수 있다.

### 6.3 최적화 기법 [설계안, 근거 표기]
| 기법 | 내용 | 근거 |
|---|---|---|
| AnimationTree 최소화 | 선수별 AnimationTree 대신 **시뮬 상태 → 클립 선택을 코드로** 하고 AnimationPlayer(또는 AnimationMixer) 하나로 재생. 블렌드는 2클립 크로스페이드로 한정 | 커뮤니티 보고(§6.2) |
| 수동 업데이트 | `callback_mode_process = MANUAL` + `advance(delta)`로 프레임 예산 내에서 직접 호출 | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_animationmixer.html) |
| 업데이트 빈도 축소 | 원거리·화면 밖 선수는 1/2~1/4 빈도로 `advance`. 레트로 15~20fps 스테핑 방침(D 문서)과 일치해 **비용과 룩을 동시에 얻음** | 공식 "reduce the animation rate for distant or occluded meshes" [확인-공식](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html), #88954 Calinou 우회책 |
| 프레임 분산 | 25명을 2~3 그룹으로 나눠 프레임마다 번갈아 포즈 갱신 | #88954 메인테이너 제안 |
| 애니메이션 LOD | 원거리 LOD 메시 + 본 축소 | [설계안] |
| VAT(정점 애니메이션 텍스처) | 스켈레톤 없이 셰이더로 재생. MultiMesh와 결합 시 팀당 1 드로우콜도 가능. 블렌딩·IK 불가, 클립 수×정점 수만큼 텍스처 증가 | 서드파티: [antzGames VAT 플러그인(MIT)](https://awesome.ecosyste.ms/projects/github.com%2Fantzgames%2Fgodot_vertex_animation_textures_plugin), [OpenVAT for Godot](https://forum.godotengine.org/t/openvat-for-godot-animated-multimeshinstance3d-using-vertex-animation-textures/139440) [확인-커뮤니티]. 성능 수치 [미확인] |
| 본 수 제한 | 본 ≤ 30(기존 예산 유지), 정점당 가중치 4개(8 가중치 미사용) | 소스에 `USE_EIGHT_WEIGHTS` 분기 존재 [확인-공식 소스] |

**VAT 판단** [설계안]: 저폴리(300~800 tris)·짧은 클립·15~20fps 스테핑이라 VAT 적합도가 높다. 다만 1차는 스켈레톤 경로로 가고, S1에서 예산(애니·스키닝 ≤ 3ms) 미달일 때 VAT를 B안으로 실측한다.

---

## 7. 고정 타임스텝과 결정론의 범위

### 7.1 Godot 쪽 사실
| 사실 | 내용 | 태그 |
|---|---|---|
| GDScript `float` | "a 64-bit double-precision floating-point number, equivalent to double in C++" | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_float.html) |
| 엔진 벡터 | "Godot uses 32-bit floating-point numbers by default" for Vector2/Vector3. `precision=double` 빌드로만 변경 | 같은 문서 |
| GDScript `int` | 부호 있는 64비트. 범위 초과 시 **조용히 wrap**(`max_int += 1` → 최솟값). `/`는 0 방향 절삭, `%`는 피제수 부호(`-5 % 3 = -2`), 양수 나머지는 `posmod()` | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_int.html) |
| 음수 시프트 | `>>`를 "effectively division by a power of 2"라고만 적고 음수 동작은 미기재 | [미확인] (C++ 구현상 산술 시프트일 것 [추정] → 테스트로 고정) |
| `Vector2i` | "values are limited to 32 bits", `%`는 절삭 나눗셈 | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_vector2i.html) |
| 정적 타입 성능 | "typed GDScript improves performance by using optimized opcodes" | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html) |
| RNG | `RandomNumberGenerator` "currently uses PCG32", "A given seed will give a reproducible sequence". 단 "The underlying algorithm is an implementation detail and should not be depended upon." `state` 저장·복원 가능. 유사 시드는 유사 스트림 가능(해시 권장). `randfn`은 Box-Muller(초월함수 사용) | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_randomnumbergenerator.html) |
| 고정 틱 | `physics_ticks_per_second` 기본 60, `_physics_process`를 그 빈도로 호출. `max_physics_steps_per_frame` 기본 8. 렌더 FPS가 틱/8 미만이면 "the game will appear to slow down"(틱을 버리지 않고 느려짐). `physics_jitter_fix`는 게임 시계를 실제 시계에서 벗어나게 함 | [확인-공식](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/ProjectSettings.xml), [Engine](https://docs.godotengine.org/en/stable/classes/class_engine.html) |
| 수학 함수 | `Math::sin/sqrt` 등이 `std::sin/std::sqrt`(플랫폼 libm) 호출 | [확인-공식 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/core/math/math_funcs.h) |
| Dictionary 순서 | "Dictionaries will preserve the insertion order". 같은 항목이라도 순서가 다르면 해시가 다름 | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_dictionary.html) |
| AnimationMixer `deterministic` | 블렌딩 누적 방식 옵션일 뿐 플랫폼 간 결정론 보장이 아님 | [확인-공식](https://docs.godotengine.org/en/stable/classes/class_animationmixer.html) |

### 7.2 고정 타임스텝만으로 플랫폼 간 결정론이 보장되지 않는 이유
| 원인 | 설명 | 출처 |
|---|---|---|
| FMA 융합 | clang 기본 `-ffp-contract=on`: 한 문장 안의 `a*b+c`를 FMA로 융합 허용(반올림 1회 vs 2회). `-ffp-model=precise`도 "FP contraction (FMA) is enabled". Godot SConstruct·Android detect.py에서 `-ffp-contract` 지정을 찾지 못함 → **엔진 C++ 수학(Vector3 연산 등)은 arm64 기기와 x86_64 CI에서 결과가 다를 수 있음** | [확인-공식](https://clang.llvm.org/docs/UsersManual.html), 소스 검색 결과는 [추정: 미지정 = 컴파일러 기본값] |
| 컴파일러·최적화 차이 | 최적화와 FMA로 빌드·컴파일러·하드웨어 간 리플레이 이식 불가(MotoGP Xbox↔PC 사례), 디버그 저장 리플레이가 릴리스에서 안 맞음 | [확인-커뮤니티: Gaffer on Games 2010](https://gafferongames.com/post/floating_point_determinism/) |
| x87 vs SSE | x87 80비트 중간값과 정밀도 제어 차이. 현대 x86_64·ARM64는 SSE/NEON 스칼라라 영향 작음 [추정] | 같은 글 |
| 초월함수(libm) | sin/cos/tan 결과가 CPU·라이브러리마다 다름(AMD vs Intel 사례). Android bionic·Apple libm·glibc는 별개 구현 [추정] | 같은 글 + Godot `std::sin` 호출 [확인-공식 소스] |
| 서브노멀 처리 | ARMv7 서브노멀 불일치 보고 | [확인-커뮤니티](https://discussions.unity.com/t/floating-point-determinism-in-unity-intel-vs-amd/813566) |
| 스레드 순서 | 병렬 처리 결과를 합치는 순서가 실행마다 다르면 부동소수 덧셈 결합법칙 깨짐으로 결과가 달라짐 | [추정: 일반 원리] |
| 컨테이너 순회 | Godot Dictionary는 삽입 순서 보존(공식). 그러나 삽입 순서 자체가 비결정적 경로(시그널 순서, 노드 트리 순서, 해시셋)에서 오면 결과가 달라짐 | [확인-공식] + [추정] |
| 엔진 물리 | Jolt 측 결정론 의존 금지 명시(PART 0 기존 근거) | [확인-커뮤니티](https://github.com/godot-jolt/godot-jolt) |
| 실무 결론 | GDC 2024 "Cross-Platform Determinism" 강연(4개 플랫폼): 고정소수점 사용 권고 | [확인-커뮤니티: 슬라이드 PDF, 검색 요약 수준](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Pollard_Bradley_CrossPlatformDeterminism+2024-03-26+09.34.19.pdf) |

### 7.3 정수 고정소수점을 GDScript로 구현할 때 주의 [설계안]
1. **오버플로가 조용하다**: int64는 wrap되고 오류가 나지 않는다 [확인-공식]. Q16.16(1/65536) 두 값의 곱은 각 절댓값이 2^31 미만일 때만 int64에 안전하다. 경기장 좌표(예: 105m×68m)를 Q16.16으로 두면 최대 약 2^23 수준이라 곱셈은 안전하지만, **거리 제곱·내적의 누적**은 범위 계산을 명세에 적는다. 디버그 빌드에서 범위 assert를 둔다.
2. **나눗셈 반올림을 함수로 고정**: `/`는 0 방향 절삭, `>>`는 음수 동작 미기재. `fx_div`, `fx_mul`(반올림 규칙 명시) 헬퍼만 쓰고 직접 `/`·`>>` 사용을 금지한다(Codex 체크리스트).
3. **초월함수 금지**: `sin/cos/atan2/sqrt`는 정수 LUT 또는 정수 뉴턴법으로 구현. 각도는 정수(예: 1회전 = 4096).
4. **float 유입 차단**: `Vector3`, `delta`, `randf`, `randfn`을 sim 코드에서 쓰지 않는다. 정적 타입(`: int`) 강제 + 린트 규칙.
5. **RNG**: 엔진 RNG 알고리즘은 "should not be depended upon"이므로 **sim 전용 PRNG를 직접 구현**(예: xorshift/PCG32 정수 구현)해 엔진 업그레이드 영향을 끊는다. 시드는 해시로 섞는다.
6. **순회 순서**: 선수 배열은 고정 인덱스(0~21) 배열로만 다룬다. Dictionary·노드 트리 순회를 sim 판정에 쓰지 않는다.
7. **틱 구동**: sim 틱은 `_physics_process` 호출 횟수에 기대지 않고, 누적 시간 → 정수 틱 수를 직접 계산해 `sim.step()`을 N회 호출한다. `max_physics_steps_per_frame`·`physics_jitter_fix`·`time_scale`의 영향을 받지 않게 하기 위함이다.
8. **성능**: GDScript는 인터프리터 VM이다. 22명 AI + 볼 60Hz를 ≤ 2ms 안에 처리할 수 있는지 공식 수치는 없다 [미확인]. S3에서 저사양 기기 측정. 초과 시 sim 코어를 **C++ GDExtension**으로 옮긴다(이 경우 NDK r28+ 빌드로 16KB 자동 충족, §2).

### 7.4 3분류 표
| 분류 | 항목 |
|---|---|
| **보장되는 범위** (공식 근거) | GDScript `int`가 64비트이고 wrap 동작을 함 / `float`가 64비트 double / 같은 시드의 `RandomNumberGenerator`는 같은 버전 안에서 재현 가능 / Dictionary 삽입 순서 보존 / `_physics_process`가 설정 틱 빈도로 호출되고 지연 시 틱을 버리지 않고 느려짐 |
| **보장되지 않는 범위** | 플랫폼·컴파일러·CPU 간 float 결과 일치(FMA, libm, 최적화) / 엔진 수학(Vector3·Transform, 32비트 float) 결과 일치 / 엔진 RNG 알고리즘의 버전 간 유지 / Jolt 등 엔진 물리 결정론 / 실제 시간과 게임 시간 동기(jitter fix·spiral 방지) / 엔진 업그레이드 후 동일 동작 |
| **우리가 테스트로 검증할 범위** [설계안] | (1) 리플레이 해시: 같은 입력 로그 → 같은 SimState 해시를 **Linux x86_64 CI, Android arm64 실기기, iOS arm64 실기기, Windows/macOS 에디터** 5곳에서 비교 (2) 골든 넘버: 킥 파라미터별 T틱 후 정수 좌표 (3) 정수 연산 경계: `fx_mul/fx_div` 음수·경계값·오버플로 직전값 단위 테스트, `>>` 음수 동작 고정 테스트 (4) 렌더 FPS 30/60/120·프레임 드랍 주입에서 sim 결과 불변 (5) 엔진 업그레이드 시 전체 리플레이 회귀 (6) 정적 검사: sim 폴더에 `float`, `Vector2/3`, `randf`, `sin`, `Dictionary` 순회 사용 금지 |

---

## 8. Unity 대체 전략

### 8.1 현행 사실
| 사실 | 내용 | 태그 |
|---|---|---|
| 현행 LTS | Unity 6.7 LTS, 2026-12-09 "available today", "two years of regular bug-fix patches". Unity 7은 "arriving in early 2027", CoreCLR 기반 | [확인-공식](https://unity.com/blog/unity-6.7-lts-is-now-available) |
| 6.7 변경 | Compile API Level을 Target API Level과 분리, edge-to-edge, Swift Xcode 프로젝트 정식, Headless Linux Editor(Docker `unity/editor-base`), CLI `render_graph` 명령("you or an AI agent"), CoreCLR 백엔드는 데스크톱 전용 experimental | [확인-공식](https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity67) |
| 16KB 지원 버전 | 6000.1+, **6000.0.38f1+**, 2022.3.56f1+, 2021.3.48f1+(확장 지원). Burst 1.8.21+ 필요. 서드파티 .so는 제작사 확인 | [확인-공식(Unity 공식 포럼 공지)](https://discussions.unity.com/t/info-unity-engine-support-for-16-kb-memory-page-sizes-android-15/1589588), [Google 문서](https://developer.android.com/games/engines/unity/unity-on-android) |
| 가격 | Personal 무료(직전 12개월 매출·펀딩 20만 달러 미만), Pro 연 2,310달러/좌석 또는 월 210달러 | [확인-공식](https://unity.com/products/pricing-updates) |
| 2026-01-12 5% 인상 | 현재 가격 페이지에는 날짜 언급 없음. 이전 공지 기준 | [확인-커뮤니티](https://www.cgchannel.com/?p=171673) (공식 원문 재확인 [미확인]) |
| Runtime Fee | 2024-09-12 폐지(기존 PART 0 근거) | [확인-공식](https://unity.com/blog/unity-is-canceling-the-runtime-fee) |

### 8.2 Godot C#(.NET) 모바일 현황
| 사실 | 내용 | 태그 |
|---|---|---|
| 4.8 문서 | "Android support is currently experimental." / "iOS support is currently experimental and has a few limitations." 웹 미지원 | [확인-공식](https://docs.godotengine.org/en/stable/tutorials/scripting/c_sharp/index.html) |
| .NET 버전 | 4.8은 .NET 10 필요. 4.5부터 16KB에 .NET 9+ 필요 | [확인-공식 4.8](https://godotengine.org/releases/4.8/), [4.5](https://godotengine.org/releases/4.5/) |
| 배포 제약 | 디지털 스토어판 에디터에는 .NET 미포함 | [확인-공식](https://godotengine.org/download/windows/) |
| 실사용 위험 | 4.6.x C# AAB에 미정렬 .so가 섞인 사례(§2.3) | [확인-커뮤니티] |

### 8.3 재사용 가능한 층 [설계안]
| 층 | Godot→Unity 재사용 | 비고 |
|---|---|---|
| 명세·GDD·골든 데이터·리플레이 로그 포맷 | **100%** | 엔진 독립 텍스트(JSON/CSV) |
| sim 코어(정수 고정소수점) | 언어에 따라 다름 | 아래 3안 |
| 튜닝 파라미터 | 데이터면 재사용 | `.tres` 대신 JSON 권장 |
| 에셋(glTF 모델·애니메이션·텍스처) | 대부분 | Blender 원본 + glTF. 임포트 설정은 재작성 |
| 렌더·카메라·UI·입력·애니메이션 배선·빌드 CI | 재작성 | 전환 비용의 대부분 |

**sim 코어 언어 3안 비교**
| 안 | 장점 | 단점 | 판단 |
|---|---|---|---|
| A. GDScript(정적 타입) | AI 친화성·반복 속도 최고, 추가 툴체인 없음 | Unity 전환 시 C#로 재작성 필요(정수 로직이라 기계적 번역 가능 [추정]) | **기본안 유지** |
| B. C#(Godot .NET) | Unity로 그대로 이식 | Godot 모바일 C#가 **experimental**(§8.2), .NET 런타임 크기·16KB 부산물 위험 | **비추천**: 1순위 엔진 쪽 리스크를 키움 |
| C. C++(GDExtension) | 성능 최고, Unity 네이티브 플러그인으로도 재사용 | 빌드 매트릭스(arm64/x86_64/iOS) 부담, AI 편집·디버깅 난도 상승 | **S3 성능 실패 시 대안** |

**보완책** [설계안]: A안을 택하되, sim 코어 규칙을 "GDScript 전용 기능 미사용(시그널·노드·Variant 동적 타입 금지)"으로 제한하면 C# 기계 번역이 쉬워진다. 골든·리플레이 테스트가 번역 정확성을 그대로 검증한다.

### 8.4 전환 트리거와 비용 추정
| 트리거 | 기준 [설계안] |
|---|---|
| T1 성능 | S1에서 **최적화(§6.3) + VAT B안 적용 후에도** 중급 기기 60fps 또는 저사양 30fps 미달 |
| T2 애니메이션 품질 | 사람 게이트(아트 디렉터)가 블렌딩·IK 품질 부족 판정, 2회 반복 개선 후에도 미달 |
| T3 플랫폼 | iOS/Android 실기기에서 엔진 원인 크래시·드라이버 문제가 S1~S2 기간 내 우회 불가 |
| T4 정책 | 16KB·target API 등 스토어 요건을 Godot이 일정 내 따라가지 못함(현재는 해당 없음) |

| 전환 시점 | 비용 추정 [추정, 1인+AI 에이전트 기준 상대값] |
|---|---|
| PART 1 스파이크 중 | 1~2주: 스파이크 장면·CI만 재작성 |
| 수직 슬라이스 후 | 4~8주: 렌더·애니·UI·입력·CI 재작성, sim 코어 C# 번역 + 골든 재검증 |
| 출시 직전 | 사실상 재개발 수준. 피해야 함 |
- 추가 고려: Unity 7(2027 초, CoreCLR) 직전 전환이면 6.7 LTS로 갈지 7을 기다릴지 다시 판단해야 한다 [확인-공식 일정 + 설계안].
- 비용 수치는 팀 규모·진척도 가정에 따른 추정이다. 근거 데이터 없음.

---

## 9. 결론

### 9.1 판단: **조건부 유지**
근거:
1. 기존 차단 항목(16KB)은 **공식 근거로 해소**됐다. 4.5부터 기본 지원, 4.8 템플릿은 NDK r29·AGP 8.13.2. target API 36도 기본값이다(§2, §3).
2. iOS는 Metal 네이티브가 기본이고 프라이버시 매니페스트를 export에서 생성한다. Xcode 26 요건은 CI의 Xcode 버전 문제다(§4).
3. 스키닝은 두 렌더러 모두 GPU 처리임을 소스로 확인했다(§5.2).
4. 다만 새 리스크가 드러났다. **Compatibility(OpenGL) 스키닝 성능 이슈가 2026-12 현재 미해결**(#88954)이고, 커뮤니티 보고는 AnimationTree 비용을 반복해서 지목한다. "저사양은 Compatibility로 폴백"이라는 기존 전략이 성립하는지 모른다.
5. 결정론 설계(정수 고정소수점, 엔진 물리 미사용)는 공식 문서로 더 강하게 뒷받침된다. 엔진 RNG도 쓰지 않는 쪽으로 강화한다.

철회 조건: §8.4 T1~T3 중 하나가 PART 1에서 발생.

### 9.2 기존 PART 0 문서 정정 사항
| 문서 | 기존 | 정정 |
|---|---|---|
| ENGINE_COMPARISON §4 차단 확인 1 | 16KB [미확인, 차단] | 4.5+ 지원 [확인-공식]. S4 실빌드 검사로 종결 |
| TECHNICAL_FEASIBILITY §7-2 | 스키닝 경로 미확인 | Mobile=컴퓨트, Compatibility=트랜스폼 피드백 [확인-공식 소스]. Compatibility 성능 이슈 #88954 추가 |
| C 초안 §4.1 | 저사양 = Compatibility + 30fps | "후보". S1 실측으로 결정 |
| C 초안 §4.3 | 3D 해상도 스케일링 세부 미확인 | `SCALING_3D_MODE_NEAREST` 존재 [확인-공식 소스], 렌더러별 지원 [미확인] |
| C 초안 §6 | C# 모바일 [추정] | 4.8 문서상 Android·iOS 모두 experimental [확인-공식] |
| ENGINE_COMPARISON §1 | Godot 4.8 | 4.8.0 stable, 4.8.1 미출시. LTS 없음, 지원 정책 표 추가 |

### 9.3 PART 1 스파이크 수정안 [설계안]
| ID | 내용 | 통과 기준 |
|---|---|---|
| **S1 (수정)** 스킨드 메시 25개 | 선수 300~800 tris·본 ≤ 30·가중치 4, AnimationPlayer + 수동 `advance`, 레트로 Nearest 스케일링. **Mobile 렌더러와 Compatibility 렌더러를 각각** 측정. 기기: 저사양 Android(Vulkan 불안정 등급) 1대, 중급 Android 1대, 구형 iPhone 1대. 프로파일러: Android Perfetto, Apple Instruments([공식 블로그 근거](https://godotengine.org/article/godot-mobile-update-apr-2026/)) | 중급 60fps, 저사양 30fps, 애니·스키닝 ≤ 3ms. 10분 연속 유지율 기록 |
| **S1-b (신규)** 최적화 사다리 | S1 미달 시 순서대로: 업데이트 빈도 1/2 → 프레임 분산 → 원거리 LOD → **VAT + MultiMesh** | 각 단계 ms 기록. 최종 미달이면 T1 |
| **S2 (보강)** iOS end-to-end | CI(macOS, **Xcode 26**)에서 export → archive → TestFlight. `PrivacyInfo.xcprivacy` 생성 확인, 업로드 경고 확인, Metal 드라이버 실기기 동작 | TestFlight 설치·실행, 업로드 경고 0 |
| **S3 (보강)** 결정론·성능 | 정수 고정소수점 볼 + 22명 더미 AI를 GDScript로. 리플레이 해시를 **5개 환경**(§7.4)에서 비교. 저사양 Android에서 sim ≤ 2ms 측정 | 해시 5/5 일치, sim ≤ 2ms. 실패 시 C++ GDExtension 안 검토 |
| **S4 (신규)** 16KB·Play 빌드 게이트 | 릴리스 AAB에 대해 `bundletool ... grep alignment`, APK 추출 후 `check_elf_alignment.sh`, `zipalign -c -P 16`, `llvm-readelf` RELRO 확인. 16KB 에뮬레이터 또는 Pixel 16KB 모드에서 실행. targetSdk 36 확인. CI에 상시 편입 | 모든 .so ALIGNED, 16KB 기기 정상 실행 |
| S5 (선택) | Unity 6.7 LTS로 S1 동일 장면 비교 측정(전환 비용 산정용) | S1 미달일 때만 |

**버전 운영** [설계안]: 스파이크는 4.8.0, 프로덕션은 4.8.1 이상 고정. 4.9 stable 출시 시점(2027 중반 예상)에 연 1회 업그레이드 + 리플레이 회귀. Play target API 37 공지(예상 2027) 시 같은 창구에서 대응.

---

## 10. 미확인 목록 (다음 라운드)
1. Godot 4.8의 iOS export에 필요한 최소 Xcode 버전(공식 문서에 없음)
2. `SCALING_3D_MODE_NEAREST`의 Mobile·Compatibility 렌더러 지원 여부(클래스 레퍼런스에 제한 문구 없음)
3. Godot 엔진 바이너리가 쓰는 Apple Required Reason API 목록
4. GDScript `>>` 음수 동작 공식 명세
5. 4.6~4.8 엔진 .so 16KB 관련 공식 이슈 유무(검색 범위 한정)
6. 22명 규모 Godot 모바일 공식 벤치마크(없음으로 판단, 자체 측정으로 대체)
7. Unity 2026-01-12 가격 인상의 현행 공식 원문
8. Google Play API 37 요건 일정

## 11. 출처 일람 (접속일 2026-12-15)
- Godot 다운로드: https://godotengine.org/download/windows/
- Godot 릴리스 블로그: https://godotengine.org/blog/release/
- Godot 4.8 릴리스: https://godotengine.org/releases/4.8/
- Godot 4.8 RC 3: https://godotengine.org/article/release-candidate-godot-4-8-rc-3
- Godot 4.5 릴리스(16KB): https://godotengine.org/releases/4.5/
- Godot 릴리스 정책: https://docs.godotengine.org/en/stable/about/release_policy.html
- Godot 모바일 업데이트 2026-04: https://godotengine.org/article/godot-mobile-update-apr-2026/
- PR #106358: https://github.com/godotengine/godot/pull/106358 / 이슈 #106313: https://github.com/godotengine/godot/issues/106313
- 이슈 #88954: https://github.com/godotengine/godot/issues/88954
- 4.8 소스(config.gradle, mesh_storage.cpp, gles3 mesh_storage.cpp, skeleton.glsl, ios export_plugin, apple_embedded export, ProjectSettings.xml, Viewport.xml, math_funcs.h): https://raw.githubusercontent.com/godotengine/godot/4.8-stable/ 하위 각 경로(본문 링크)
- Godot 문서: Android export https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html , iOS export https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html , EditorExportPlatformAndroid https://docs.godotengine.org/en/stable/classes/class_editorexportplatformandroid.html , EditorExportPlatformIOS https://docs.godotengine.org/en/stable/classes/class_editorexportplatformios.html , 렌더러 https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html , 내부 렌더링 https://docs.godotengine.org/en/stable/engine_details/architecture/internal_rendering_architecture.html , 해상도 스케일링 https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html , 3D 최적화 https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html , MultiMesh https://docs.godotengine.org/en/stable/classes/class_multimesh.html , AnimationMixer https://docs.godotengine.org/en/stable/classes/class_animationmixer.html , float https://docs.godotengine.org/en/stable/classes/class_float.html , int https://docs.godotengine.org/en/stable/classes/class_int.html , Vector2i https://docs.godotengine.org/en/stable/classes/class_vector2i.html , RNG https://docs.godotengine.org/en/stable/classes/class_randomnumbergenerator.html , Dictionary https://docs.godotengine.org/en/stable/classes/class_dictionary.html , Engine https://docs.godotengine.org/en/stable/classes/class_engine.html , 정적 타입 https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html , C# https://docs.godotengine.org/en/stable/tutorials/scripting/c_sharp/index.html , iOS 컴파일 https://docs.godotengine.org/en/stable/engine_details/development/compiling/compiling_for_ios.html
- Google: 16KB https://developer.android.com/guide/practices/page-sizes , target SDK https://developer.android.com/google/play/requirements/target-sdk , Godot export 가이드 https://developer.android.com/games/engines/godot/godot-export , Unity 가이드 https://developer.android.com/games/engines/unity/unity-on-android
- Apple: https://developer.apple.com/news/upcoming-requirements/
- Clang: https://clang.llvm.org/docs/UsersManual.html
- Unity: https://unity.com/blog/unity-6.7-lts-is-now-available , https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity67 , https://discussions.unity.com/t/info-unity-engine-support-for-16-kb-memory-page-sizes-android-15/1589588 , https://unity.com/products/pricing-updates
- 커뮤니티: https://forum.godotengine.org/t/release-aab-violates-android-15-16kb-page-alignment-requirement-4-6-2/140036 , https://forum.godotengine.org/t/performance-of-crowds-of-animated-rigged-characters-in-3d/130409 , https://forum.godotengine.org/t/skeletons-lagging-game-even-not-actively-simulated/103690 , https://gafferongames.com/post/floating_point_determinism/ , https://discussions.unity.com/t/floating-point-determinism-in-unity-intel-vs-amd/813566 , GDC 2024 슬라이드(본문 링크), VAT 플러그인(본문 링크), https://www.cgchannel.com/?p=171673
