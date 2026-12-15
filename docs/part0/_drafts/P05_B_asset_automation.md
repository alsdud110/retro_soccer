# P05-B. 에셋 자동화 설계: "사용자 수작업 0"에 가까운 선수·모션·경기장·이펙트 파이프라인

- 작성 역할: 테크니컬 아티스트 / 에셋 자동화 리드
- 작성일·조회일: **2026-12-15** (아래 가격·라이선스·버전은 모두 이 날짜 기준)
- 전제: 엔진 **Godot 4.x 잠정 승인**(조회일 최신 안정판 **4.8-stable, 2026-12-10** [확인](https://godotengine.org/download/archive/)). iOS/Android, 최종 11대11, 로우폴리 레트로 3D. 실제 국가명은 쓰되 선수 이름·외형·유니폼·엠블럼은 자체 제작한다. 원작 에셋은 쓰지 않는다.
- 선행 문서: `../PART_0_ASSET_PIPELINE.md`, `D_asset_pipeline.md`. 이 문서는 그 내용을 **반복하지 않고** 검증·갱신·구체화한다(§0에 갱신 사항 정리).
- 태그: **[확인](URL)** 1차 출처 직접 열람 / **[확인-2차]** 2차 출처·검색 요약 / **[추정]** / **[설계안]**. 라이선스가 불명확하면 **"사용 보류"**로 표시한다. 법률 자문이 아니다.

---

## 0. 요약: PART 0 대비 바뀐 점

| # | 항목 | PART 0 판정 | 이번 검증 결과 | 영향 |
|---|---|---|---|---|
| 1 | **CMU Mocap 원문** | 미열람, [확인-2차] | 원 사이트 열람 성공. "상업 판매 제품에 포함 가능, 데이터 자체 재판매 금지(변환본 포함)" [확인](http://mocap.cs.cmu.edu/). FAQ: "copied, modified, or redistributed without permission" [확인](http://mocap.cs.cmu.edu/faqs.php). **축구 관련 클립은 '공 차기'(Subject 10·11)뿐이고 헤딩·슬라이딩·GK 다이브·세리머니는 없다** [확인](http://mocap.cs.cmu.edu/search.php?subjectnumber=%25&motion=soccer) | 킥 참고용 소스로 쓸 수 있다. 축구 모션 전체를 맡기기엔 부족하다 |
| 2 | **Mixamo 공식 FAQ** | helpx 403, 커뮤니티 사본으로 대체 | Wayback 2026-12-07 사본으로 원문 확인: "royalty free for personal, commercial, and non-profit projects including … Create video games" [확인](http://web.archive.org/web/20261207132729/https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html). 2025년 6월 이후 로그인·다운로드 장애 보고가 반복된다 [확인-2차](https://community.adobe.com/questions-696/mixamo-down-589830). 공식 API는 여전히 없다 | 약관상 사용 가능. **서비스 지속성 리스크는 더 커졌다** |
| 3 | **Rokoko 무료 모션** | 약관 불명, 보류 | Studio 약관 v2.0.1(2026-07-16 시행) §5.1: **"각 Rokoko Asset 라이선스는 계정을 보유한 기간으로 한정"**, §5.3 재배포 금지, §5.4 AI 학습 금지 [확인](https://www.rokoko.com/studio-term-of-use) | 출시 후 계정을 해지하면 권리가 사라질 수 있다 → **사용 보류 유지(근거 확정)** |
| 4 | **Unity Asset Store 타 엔진 사용** | EULA에 명시 없음, 보류 | Unity 공식 지원 문서(2025-07-02 갱신): **"You can use Unity Asset Store assets with other engines"**(EULA 준수 조건) [확인](https://support.unity.com/hc/en-us/articles/34387186019988-Can-I-use-assets-from-the-Asset-Store-with-other-engines). 단 EULA §2.2.1.1(g)는 AI 학습·입력 사용을 금지한다 [확인](https://unity.com/legal/as-terms) | **Godot에서 쓸 수 있다.** 다만 AA Soccer Mega 팩은 **판매 중단(deprecated)** [확인](https://assetstore.unity.com/packages/3d/animations/aa-soccer-mega-animations-pack-241419) |
| 5 | **AI 텍스트→모션 오픈 모델** | 미조사 | MoMask 코드는 MIT지만 학습 데이터 HumanML3D의 원천인 **AMASS가 상업 사용과 상업용 모델 학습을 금지**한다 [확인](https://amass.is.tue.mpg.de/license.html). **HY-Motion 1.0은 한국을 적용 지역에서 빼고, 지역 밖 Output 사용도 금지**한다 [확인](https://raw.githubusercontent.com/Tencent-Hunyuan/HY-Motion-1.0/master/License.txt) | 오픈 T2M 모델은 **사용 보류 또는 금지** |
| 6 | **MakeHuman/MPFB2 출력물** | 미조사 | 코드는 GPLv3, 에셋은 CC0. 출력물(FBX·스크립트 생성 데이터 포함)에는 **권리를 주장하지 않는다** [확인](https://raw.githubusercontent.com/makehumancommunity/mpfb2/master/LICENSE.md). v2.0.18(2026-10-11), Blender 4.2 이상 필요, `game_engine`·`mixamo` 리그 제공 [확인](https://github.com/makehumancommunity/mpfb2) | 절차 생성의 **베이스 메시 후보**로 쓸 수 있다 |
| 7 | **Godot 모바일 렌더러 기능** | [추정] | Compatibility에서 GPU 파티클 지원(4.0, PR #68426) [확인](https://github.com/godotengine/godot/pull/68426). **파티클 트레일은 Compatibility 미지원** [확인](https://docs.godotengine.org/en/stable/tutorials/3d/particles/trails.html). instance uniform은 Compatibility에서도 지원(4.4, PR #96819) [확인](https://github.com/godotengine/godot/pull/96819). **자동 인스턴싱은 Forward+ 전용** [확인](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) | 이펙트·바리에이션 설계를 렌더러별로 나눈다(§4, §8) |

**최종 권고(§9)**: **B안 "절차 메시 + 자체 표준 스켈레톤 + CC0 범용 모션 + 유료 축구 모션 1팩 + Meshy 유료 보조"**. 사람이 해야 할 일은 아트 디렉션 확정, 구매·다운로드 몇 번, 갤러리 검수로 줄일 수 있다. 축구 전용 모션 중 **헤딩·GK 다이브·슬라이딩은 어떤 무료·CC 소스에도 상용 가능한 형태로 없다.** 유료 팩, Meshy 유료 플랜, 자체 키프레임 생성 중 하나는 반드시 필요하다.

---

## 1. 상업적으로 이용 가능한 로우폴리 축구 선수 모델

### 1.1 실제 확보 가능한 후보 (조회일 2026-12-15)

> 실존 선수 닮은꼴은 제외했다(예: Sketchfab "Pelé", 실명 선수 모델). 국가대표 유니폼을 본뜬 모델은 "참고만"으로 표시했다.

| 에셋 | 판매처 / URL | 가격 | 라이선스·상용 | 표기 의무 | 재배포 금지 범위 | 타 엔진 | 포맷 | 폴리곤 | 리그 | 애니메이션 | 판정 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **PS1-Style Soccer Team – 14 Customizable Players** (Blatero Studio) | Fab [확인](https://www.fab.com/listings/3117a193-2fa2-488c-aedb-a31856773d55) | **₩19,850**(세금 별도) | 페이지에 라이선스 필드 "-"로 표시. Fab Standard License로 판매된다고 보면 상용 가능 [추정] | Standard는 불필요 [확인](https://www.fab.com/eula) | 단독 재배포·재판매 금지 [확인](https://www.fab.com/eula) | Standard는 "usage is not limited to Unreal Engine" [확인](https://www.fab.com/eula) | Blend, FBX, **GLB/glTF**, OBJ, USDZ | **760 tris/인** | Mixamo 리그(개별) | **없음**("animations not included") | **레트로 룩 레퍼런스로 1순위.** 구매 화면에서 라이선스 종류를 확인한 뒤 사용. PSD로 엠블럼·번호를 바꿀 수 있으나 우리는 셰이더 방식으로 대체 |
| **Soccer Players – Rigged & Animated** (Studio Ochi) | Superhive(구 Blender Market) [확인](https://superhivemarket.com/products/soccer-players-low-poly-rigged-animated) | **US$40.00**(좌석당) | Royalty Free(마켓 표준) | 불명 | 마켓 RF 조건 [추정] | 제한 문구 없음 | BLEND, FBX, **GLB**, OBJ | 미표기 | 리그 있음(본 구조 미표기) | 6종(이름 미표기, 걷기·대화·앉기 계열) | 축구 동작이 없다. 체형·헤어 교체 참고용. **우선순위 낮음** |
| **Low Poly Football Player Character – Rigged – Game Ready** | CGTrader [확인-2차](https://www.cgtrader.com/3d-models/character/man/low-poly-football-player-character-rigged-game-ready) | US$19.99 | CGTrader Royalty Free | 불필요 | §21A: "proprietary format" 안에 포함, 최종 사용자 추출 방지 조치 필요 [확인](https://www.cgtrader.com/pages/terms-and-conditions) | 엔진 제한 없음 | 미확인(페이지 차단) | 미확인 | Mixamo 호환 리그 [확인-2차] | 미확인 | 페이지 원문을 못 열었다 → **사용 보류(구매 전 확인)** |
| **Customizable Lowpoly Soccer Player** | CGTrader [확인-2차](https://cgtrader.com/3d-models/character/man/customizable-soccer-player-rigged) | US$15.00 | Royalty Free **No AI** | 불필요 | 위와 같음, AI 학습 금지(§21B) [확인](https://www.cgtrader.com/pages/terms-and-conditions) | 제한 없음 | 미확인 | 미확인 | 리그 있음 | 미확인 | **사용 보류(원문 미열람)** |
| **King Football – Player** | Sketchfab [확인](https://sketchfab.com/3d-models/king-football-player-2141b7427c5a4b84b9dd9851a4a5d5ce) | 무료 | **CC BY 4.0**(상용 가능) | **필요**(저작자 표기) | CC BY: 재배포 허용(표기 조건) | 제한 없음 | glTF(Sketchfab 기본 변환) [추정] | **2,288 faces** | 있음(애니 4개) | 4종(내용 미확인) | 2026-11 게시. 표기 조건을 지키면 쓸 수 있다. 품질·리그 확인 필요 |
| **Young Boy Football Player \| Low Poly** | Sketchfab [확인](https://sketchfab.com/3d-models/young-boy-football-player-low-poly-6c8024d0c1d4481b8c32d5f4cd8d2292) | 무료 | CC BY 4.0 | 필요 | 위와 같음 | 제한 없음 | glTF [추정] | 4,020 faces | 없음 | 없음 | 아동 체형이라 부적합. 참고만 |
| **Ukrainian football player.01** | Sketchfab [확인](https://sketchfab.com/3d-models/ukrainian-football-player01-679ffd65b3fd4e6498d28a47048c2f24) | 무료 | CC BY 4.0 | 필요 | 위와 같음 | 제한 없음 | glTF [추정] | **636 faces** | 있음(애니 2개) | 2종 | 폴리곤 수는 레트로에 딱 맞지만 **실제 대표팀 유니폼을 본떴을 수 있다** → 메시만 참고, 텍스처 사용 금지 |
| **White Football Player Animated** (Code This Lab) | Fab [확인](https://www.fab.com/listings/577ccb6e-afac-4c05-9ac1-250ba013a5ef) | ₩26,471 | 라이선스 필드 "-" | — | — | 포함 포맷이 **Unreal Engine뿐** | UE 프로젝트 | **116,307 tris** | 자체 리그(Epic 스켈레톤 아님) | 31종(헤딩·오버헤드킥·슬라이딩 태클·가슴 트래핑·스로인 포함, **GK 없음**) | 고폴리라 메시는 부적합. **모션만 쓰려 해도 UE→FBX 추출이 필요** → 우선순위 낮음 |
| **Quaternius Universal Base Characters** | quaternius.com [확인](https://quaternius.com/packs/universalbasecharacters.html) | Standard 무료 일부 / Source 유료(가격은 이미지로만 표시) | **CC0** | 불필요 | 없음 | UE·Godot·Unity | FBX, OBJ, Blend, **glTF** | 평균 **13k tris** | UAL 호환 휴머노이드 | 없음(UAL과 함께 사용) | 체형 6종, 헤어 20종. 폴리곤이 많아 **데시메이트가 필수**. "범용 사람" 베이스 후보 |
| **Kenney Animated Characters 3** | kenney.nl [확인](https://kenney.nl/assets/animated-characters-3) | 무료 | CC0 | 불필요 | 없음 | 제한 없음 | 미표기 | 미표기 | 있음 | 애니 포함(좀비·생존자) | 축구와 무관. 참고만 |
| Poly Pizza "soccer" 검색 | [확인](https://poly.pizza/search/soccer) | — | — | — | — | — | — | — | — | — | **축구 선수 캐릭터 0건**(공·골대·경기장 소품뿐) |
| itch.io | 검색 [확인-2차] | — | — | — | — | — | — | — | — | — | 리그된 상용 축구 선수는 찾지 못함(3D 프린트용 €7.99 정적 모델뿐) |
| OpenGameArt | 403 차단 | — | — | — | — | — | — | — | — | — | **미조사**(다음 회차 Wayback으로 재시도) |

**TurboSquid 조건 주의 [확인](https://blog.turbosquid.com/royalty-free-license/)**: 게임 사용은 허용된다. 단 "공개 소프트웨어로 열 수 없는 독점 포맷" 안에 넣어야 하고, 회사 명의로 사면 회사 전체에 적용된다. Godot `.pck`는 공개 도구로 풀 수 있다고 알려져 있다 [추정] → TurboSquid 에셋을 쓰려면 **PCK 암호화**(Godot 내보내기 옵션)를 켜는 것을 전제로 한다 [설계안]. CGTrader도 "commercially reasonable measures"를 요구하므로 같은 조치를 적용한다.

### 1.2 판정 [설계안]

- **완성형 상용 로우폴리 축구 선수에 축구 애니메이션까지 들어 있고 Godot에서 바로 쓸 수 있는 에셋은 찾지 못했다.** 가장 근접한 것은 Fab "PS1-Style Soccer Team"(760 tris, GLB, Mixamo 리그, 애니 없음)이다.
- 따라서 **선수 메시는 자체 절차 생성(§5)을 주력으로 한다.** 구매 에셋은 다음 용도로 쓴다. (a) 아트 디렉션 레퍼런스. (b) 절차 생성 결과가 목표 품질에 못 미칠 때의 대안 베이스.
- 어떤 메시를 고르든 **우리 표준 스켈레톤(§3)으로 리타깃**하고 **유니폼은 셰이더(§4)로 덮어쓴다.** 원래 텍스처는 출시 빌드에 넣지 않는다. 엠블럼·국가대표 디자인이 섞일 위험을 막기 위해서다.

---

## 2. 축구 동작 애니메이션 확보

### 2.1 소스별 상용 조건·포맷

| 소스 | 상태(조회일) | 상용 조건 | 표기 | 재배포 | 출력 포맷 | 판정 |
|---|---|---|---|---|---|---|
| **Mixamo** | 운영 중. 2025-06 이후 장애 보고 반복 [확인-2차](https://community.adobe.com/questions-696/mixamo-is-down-24-september-2025-589891) | 캐릭터·애니메이션 **로열티 프리, 비디오 게임 제작 명시** [확인](http://web.archive.org/web/20261207132729/https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html)(FAQ 최종 갱신 2021-09-14). Enterprise/Federated ID와 중국 국가코드 사용자는 이용 불가 | 불필요 | 원본 파일 단독 재배포 금지, ML 학습 금지 [확인-2차](https://community.adobe.com/questions-696-mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400) | FBX/DAE | **PoC에만 사용.** API가 없어 다운로드가 수작업이고 서비스 지속성이 불확실하다 |
| **Fab 축구 모션 팩** | 판매 중 | Fab Standard: 상용, 타 엔진 사용 가능, 표기 불필요. **Personal 티어는 구매 시점 기준 최근 12개월 매출 US$100k 이하** [확인-2차](https://forums.unrealengine.com/t/quick-question-on-fab-license-pricing/2030125) | 불필요 | 단독 재배포 금지 | 팩마다 다름 | 아래 2.2 참고 |
| **Unity Asset Store 축구 팩** | 일부 판매 중단 | **타 엔진 사용 가능**(공식 지원 문서) [확인](https://support.unity.com/hc/en-us/articles/34387186019988-Can-I-use-assets-from-the-Asset-Store-with-other-engines). AI 학습·입력 금지 [확인](https://unity.com/legal/as-terms) | 불필요 | 제품에 포함된 형태로만 배포 | FBX(Humanoid) [추정] | 2.2 참고. **Unity 계정과 Unity Editor로 FBX를 추출하는 단계가 수작업으로 남는다** [추정] |
| **Rokoko 무료 모션 / 12 Free Sports** | 배포 중 | 페이지 문구는 "commercial use" 허용 [확인](https://rokoko.com/resources/rokoko-mocap-12-free-sports-animations). 그러나 Studio 약관 §5.1은 **계정 보유 기간에만 라이선스 유효** [확인](https://www.rokoko.com/studio-term-of-use) | 불명 | §5.3 재배포 금지 | FBX 30fps, Mixamo 스켈레톤 | **사용 보류.** 마케팅 문구와 약관이 충돌한다. 서면 확인 전에는 쓰지 않는다 |
| **CMU Graphics Lab Mocap** | 운영 중(HTTP 접속 가능) | 상업 판매 제품에 포함 가능, 데이터 재판매 금지(변환본 포함) [확인](http://mocap.cs.cmu.edu/). 논문 발표 시에만 감사 문구 요청 | 게임은 의무 없음. 크레딧에 넣는 것을 권장 [설계안] | 데이터 단독 판매 금지 | ASF/AMC, C3D(120Hz). BVH 변환본은 외부(cgspeed) | **킥 참고용으로 사용 가능.** 4TU 변환본(CC BY-NC)은 금지. 원본 ASF/AMC를 직접 변환한다 |
| **ActorCore (Reallusion)** | 판매 중 | 라이선스 체계가 복잡하다. Standard는 외부 내보내기 허용, 게임 대량 배포는 Extended 또는 무료 Mass Distribution License 요청이 필요하다는 글이 엇갈린다 [확인-2차](https://www.reallusion.com/license/content.html) | — | 원본 재판매 금지 | FBX 등 | **사용 보류.** ActorCore 전용 축구 팩도 찾지 못했다 |
| **Meshy Animate** | 운영 중 | 무료 플랜 CC BY 4.0, **유료 플랜 Private·완전 상용** [확인](https://docs.meshy.ai/en/webapp/pricing). 리깅·프리셋 애니 0 크레딧, **Text to Motion은 크레딧 차감**, 무료 세트 밖 클립은 유료 플랜 필요 | 무료 플랜만 필요 | 약관 확인 필요 | **FBX, GLB, USDZ** [확인](https://docs.meshy.ai/en/webapp/guides/animate) | **자동화 보조 소스로 유력**(API 있음). 2.3 참고 |
| **DeepMotion (Animate 3D / SayMotion)** | 운영 중 | **Freemium은 개인·비상업만.** 라이선스가 있는 애니메이션은 유료 플랜에서만 [확인](https://deepmotion.com/faq) | — | 약관 미확인 | FBX, BVH, MP4, GLB(커스텀 캐릭터만) | 유료 플랜이면 가능. 영상→모션이므로 **촬영이 필요해 "수작업 0"과 맞지 않는다** |
| **Plask** | 운영 중 [확인-2차](https://plask.ai/pricing) | 현행 상용 조건 원문 미확인 | — | — | FBX 등 [추정] | **사용 보류** |
| **MoMask 등 HumanML3D 기반 오픈 T2M** | 공개 | 코드 MIT [확인](https://github.com/EricGuo5513/momask-codes). 학습 데이터 원천 AMASS는 **상업 사용과 상업용 모델 학습 금지** [확인](https://amass.is.tue.mpg.de/license.html) | — | — | BVH, NumPy(22관절) | **사용 보류**(가중치가 비상업 데이터로 학습됨) |
| **HY-Motion 1.0 (Tencent)** | 공개 | **한국·EU·UK 제외, 지역 밖 Output 사용 금지** [확인](https://raw.githubusercontent.com/Tencent-Hunyuan/HY-Motion-1.0/master/License.txt) | — | — | — | **사용 금지**(Hunyuan3D와 같은 판정) |
| Bandai Namco Research Motion Dataset | 공개 | **CC BY-NC 4.0** [확인](https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset) | — | — | BVH | **사용 금지**(비상업) |
| Ubisoft LaFAN1 | 공개 | **CC BY-NC-ND 4.0** [확인](https://github.com/ubisoft/ubisoft-laforge-animation-dataset) | — | — | BVH | **사용 금지** |
| 100STYLE | 공개 | **CC BY 4.0**(상업 작업에서 표기 요청) [확인-2차](https://ianxmason.github.io/100style) | 필요 | 허용 | BVH | 이동 스타일(조깅·백스텝 등) 보조로 사용 가능. 원문 재확인 후 등록 |
| Quaternius UAL 1 | 판매 중 | **CC0**. itch: Standard 무료 45종 / **Pro US$9.99+ 120종 이상 / Source US$14.99+(.blend)** [확인](https://quaternius.itch.io/universal-animation-library) | 불필요 | 없음 | FBX, GLB, Blend. 루트모션 있음·없음 두 버전 | **범용 이동 모션 주력** |
| Quaternius UAL 2 | 판매 중 | CC0, 130종 이상, Source 유료 [확인](https://quaternius.com/packs/universalanimationlibrary2.html) | 불필요 | 없음 | FBX, GLB, Blend | 전투·파쿠르 → 넘어짐·구르기 소재 |
| KayKit Character Animations | 판매 중 | CC0, 무료 또는 Source **US$14.99+** [확인](https://kaylousberg.itch.io/kaykit-character-animations) | 불필요 | 없음 | FBX, glTF, (Source) blend | **Jumping, Cheering** 있음 → 세리머니 보조 |

### 2.2 축구 전용 유료 팩 (조회일 2026-12-15)

| 팩 | 판매처 | 가격 | 내용 | 포맷·리그 | 주의 | 판정 |
|---|---|---|---|---|---|---|
| **Ultimate Soccer-Football Motion Set** (Maxdesign-3D) | Fab [확인](https://www.fab.com/listings/a273e2ac-554f-4d90-b0ed-9ac4b9cb65b0) | **₩107,251**(세금 별도) | "150+ Football Soccer Animations"(개별 목록 미공개) | **FBX**, UE4/UE5/Unity Humanoid 호환 | 리스팅에 **"Generated with AI: Yes"** 표시. 생성 도구의 라이선스 연쇄(학습 데이터·출력 조건)를 알 수 없다 | **구매 전 판매자에게 서면 문의**: 생성 도구, 클립 목록, GK 다이브 포함 여부 |
| **Football Moves Pack** (Jane Gintsar) | Fab [확인](https://www.fab.com/listings/d55b01a5-2224-4257-b250-15af6a7e8c21) | ₩6,608 | 11개 모션(킥·패스·리시브·GK 동작·필드 플레이) | **Unreal Engine 포맷만** | UE에서 FBX로 추출해야 한다 | 싸지만 추출 수작업 → 우선순위 낮음 |
| **AA Soccer Player Animations** (activeanimation) | Unity [확인](https://assetstore.unity.com/packages/3d/animations/aa-soccer-player-animations-package-237656) | **US$67.99** | 페이지 텍스트에 목록 없음(PART 0: 태클 포함 [확인-2차]) | FBX/Humanoid [추정] | v1.0(2022-11-28) 이후 갱신 없음 | 후보 |
| **Football Animations Pack** (Asset Theory) | Unity [확인](https://assetstore.unity.com/packages/3d/animations/football-animations-pack-241444) | **US$38**(Single Entity) | 목록 미확인 | 미확인 | v1.0(2023-01-20) | 후보(목록 확인 필요) |
| **Studio33 Interactive [Soccer 8]** | Unity [확인](https://assetstore.unity.com/packages/3d/animations/studio33-interactive-soccer-8-210013) | 페이지 표기 **US$900** | PART 0: 슬라이딩 태클·다이빙 헤딩 [확인-2차] | 미확인 | 가격이 PART 0 시점과 크게 다르다 → 재확인 필요 | 예산 과다 |
| AA Soccer Mega Animations Pack | Unity | — | — | — | **판매 중단(deprecated)** [확인](https://assetstore.unity.com/packages/3d/animations/aa-soccer-mega-animations-pack-241419) | 확보 불가 |

### 2.3 Meshy 애니메이션 라이브러리 실사 [확인](https://www.meshy.ai/animation-library)

- 프리셋은 600종 이상(Walk & Run / Daily Actions / Dancing / Fighting / Body Movements) [확인](https://docs.meshy.ai/en/webapp/guides/animate).
- 축구 관련으로 확인한 이름(73페이지 중 1페이지 기준): **"Kick a Soccer Ball"**, Simple Kick 등 킥 17종, **Dive Down and Land** 3종, **Slide** 계열 4종(Slide Light, Sliding Stumble 등), **Victory Cheer / Victory Fist Pump** 등 환호 9종, 던지기 7종.
- **헤딩·GK 다이브(옆으로 뻗는 세이브)·GK 캐치는 프리셋에서 찾지 못했다.** → Text to Motion(유료 크레딧)으로 생성을 시도하는 것이 대안이다. 품질은 PoC로 검증해야 한다 [추정].
- API로 `rig_task_id` + `action_ids`를 보내면 한 파일에 여러 클립을 받는다 [확인](https://docs.meshy.ai/api/animation-library.md) → **다운로드 수작업 없이 CI에서 호출할 수 있다.** 단 Meshy가 리깅한 캐릭터 기준이므로, 받은 클립을 우리 표준 스켈레톤으로 리타깃하는 단계(§3)가 필요하다 [설계안].

### 2.4 동작별 확보 가능성

범례: ◎ 상용 가능하고 품질 기대됨 / ○ 상용 가능, 보정 필요 / △ 조건부(유료·미검증) / × 없음 / 보류 = 라이선스 문제

| 동작 | Quaternius·KayKit (CC0) | CMU (제품 포함 가능) | Mixamo (PoC) | Fab·Unity 축구 팩 (유료) | Meshy 유료 | 자체 키프레임 스크립트 [설계안] |
|---|---|---|---|---|---|---|
| 이동(조깅·스프린트·백스텝·스트레이프) | ◎ | ○ | ◎ | ◎ | ◎ | 불필요 |
| **킥(패스·슛·롱킥)** | × | **○**(Subj. 10·11 "kick ball") | ○ [추정] | ◎(팩 대부분) | ○("Kick a Soccer Ball") | ○(포즈 3~4개 + 보간) |
| 발리·오버헤드킥 | × | × | △ [추정] | ○(White Football Player에 Overhead Kick) | △(T2M) | △ |
| **헤딩** | × | × | △ [추정] | ○(White Football Player "Header", Studio33 다이빙 헤딩) | △(T2M만) | ○(점프 + 목 회전으로 단순) |
| **슬라이딩 태클** | × | × | △ [추정] | ○(White Football Player "Slide Tackle") | △(Slide 계열 프리셋을 변형) | ○(루트 이동 + 고정 포즈) |
| **GK 다이브** | × | △("Run Dive Over Roll"은 앞구르기 다이브) | △ [추정] | △(Football Moves Pack "GK movements", 목록 미공개) | △(T2M) | **○(레트로 룩에서는 포즈 3개 + 스테핑이면 충분하다고 판단)** |
| GK 캐치·펀칭·스로 | × | △(미식축구 throw/catch) | △ | △ | △ | ○ |
| 스로인 | × | × | △ | ○(White Football Player "Thrown-in") | △ | ○ |
| 넘어짐·일어서기 | ○(UAL2 사망·구르기) | ○(fall on face 등) | ○ | ○ | ○ | 불필요 |
| **세리머니** | ○(KayKit Cheering, UAL 이모트) | × | ○ | ○(Exultation) | ◎(Victory Cheer 등) | 불필요 |

**결론 [설계안]**: CC0만으로는 **킥·헤딩·슬라이딩·GK 다이브를 만들 수 없다.** 1998 아케이드 감각(15~20fps 스테핑, 300~800 tris)에서는 **키포즈 몇 개를 스크립트로 보간하는 방식**이 품질 면에서도 충분할 가능성이 높다 [추정]. 그래서 "유료 팩 1개로 기준 품질을 확보하고, 부족한 동작은 자체 키포즈 생성으로 채운다"를 권한다.

---

## 3. 공통 스켈레톤 + 리타기팅 자동화

### 3.1 Godot 임포트 시 자동 리타깃 [확인](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html)

- 고급 임포트 설정에서 Skeleton3D의 **Retarget > `bone_map`**에 BoneMap과 **SkeletonProfileHumanoid**를 지정하면, 본 이름 패턴 매칭으로 **자동 매핑**된다. 실패한 본은 수동으로 지정해야 하며, 문제는 경고(자홍·빨강 표시)만 하고 임포트는 막지 않는다.
- 옵션:
  - **Remove Tracks**(Except Bone Transform / Unimportant Positions / Unmapped Bones): 공유 애니메이션 라이브러리용
  - **Unique Node(Bone Renamer)**: 씬 계층과 무관한 트랙 경로
  - **Rest Fixer**(Apply Node Transforms / Normalize Position Tracks / **Overwrite Axis** / **Fix Silhouette**): A포즈를 T포즈 기준에 맞춤
- 한계: Overwrite Axis는 원래 Bone Rest가 중요할 때 "horrible results"를 낼 수 있다. Fix Silhouette는 실루엣 차이가 크거나 본 롤이 다르면 해결하지 못한다. 굽은 무릎·힐 높이는 `base_height_adjustment`가 필요하다.
- **SkeletonProfileHumanoid는 56본**(몸통·팔·다리 26본 + 손가락 30본). Root, Hips(scale base), Spine, Chest, UpperChest, Neck, Head, Jaw, Eyes 등으로 구성된다 [확인](https://docs.godotengine.org/en/stable/classes/class_skeletonprofilehumanoid.html).
- 이 설정은 `.import` 파일에 저장되고 VCS에 커밋한다 [확인](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html) → **같은 설정을 여러 파일에 스크립트로 복제할 수 있다** [설계안](§6).

**판정**: Godot만으로도 **"임포트 시 자동 리타깃"은 가능하다.** 단 (1) 본 이름이 표준 영어 이름이어야 하고 (2) 레스트 포즈 차이가 크면 품질이 떨어진다. Mixamo의 `mixamorig:` 접두어 처리 여부는 공식 문서에 없다 → 검증 항목 [추정].

### 3.2 표준 스켈레톤 결정 [설계안]

| 안 | 내용 | 장점 | 단점 |
|---|---|---|---|
| **S1: 자체 "RS-Humanoid-22" 스켈레톤** | SkeletonProfileHumanoid 이름을 그대로 쓰고 손가락·Jaw·Eye·UpperChest를 뺀 **22본**(Root, Hips, Spine, Chest, Neck, Head, 양쪽 Shoulder·UpperArm·LowerArm·Hand, UpperLeg·LowerLeg·Foot·Toes) | Godot 자동 매핑이 100% 맞는다. 모바일 스키닝 비용 최소. PART 0의 "본 ≤30" 기준 충족 | 외부 모션을 전부 이 스켈레톤으로 bake해야 한다 |
| S2: Mixamo 스켈레톤 | Mixamo 본 이름 그대로 | Fab PS1 팩·Rokoko·여러 팩과 호환 | `mixamorig:` 접두어, 손가락 본 포함, Mixamo 종속 |
| S3: Quaternius UAL 리그 | CC0 리그 | 범용 모션 120~250종이 바로 맞는다 | 본 이름 체계가 v2.0에서 바뀌었다 [확인](https://quaternius.itch.io/universal-animation-library) → 버전 고정 필요 |

**권고: S1.** 모든 소스(UAL, CMU, Mixamo, 유료 팩, Meshy)는 Blender 단계에서 S1으로 **bake**한다. Godot BoneMap은 "안전망"으로만 쓴다.

### 3.3 Blender 헤드리스 리타깃

- Blender Extensions 플랫폼의 애드온은 **GPL-3.0-or-later**가 의무다 [확인-2차](https://extensions.blender.org/add-ons/retarget/). 후보:
  - **Retarget**(KBS-DEV, v5.0.1, 2026-05-28): Blender 5.1에서 동작하지 않는다는 리뷰가 있다
  - **Humanoid Remap Studio**: Blender 5.3 이상 미지원 표시
  - **ReNim**(GPL-3.0, 노드 에디터 방식)
  - 유료 **MotionBridge**(GPL, Superhive)
  - 이 중 **공식적으로 헤드리스(CLI) 사용을 문서화한 것은 찾지 못했다.**
- GPL 애드온으로 만든 **애니메이션 데이터는 프로그램 로직이 아니므로** 게임에 GPL이 전파되지 않는다고 보는 것이 일반적이다 [추정]. 다만 애드온 코드를 저장소에 포함해 배포하지는 않는다.
- **권고 방식 [설계안]: 자체 bpy 스크립트(약 200~300줄 규모)로 구현**
  1. 소스 FBX/BVH/GLB 임포트(`bpy.ops.import_scene.fbx` / `import_anim.bvh` / `import_scene.gltf`)
  2. `bonemap/<source>.json`(소스 본 → S1 본)과 레스트 보정 회전(쿼터니언)을 로드
  3. S1 아머처의 각 본에 Copy Rotation(월드 공간) 제약을 걸고, Hips만 Copy Location을 추가하고 키 높이 비율로 스케일
  4. `bpy.ops.nla.bake(visual_keying=True, clear_constraints=True, frame_step=N)`로 bake
  5. 루트모션 처리: Hips의 XZ 이동을 Root로 옮기거나 제거(정책은 클립 메타데이터로 지정)
  6. glTF 내보내기(§5.2)
- **리그 불일치 해결 체크리스트 [설계안]**
  - A포즈↔T포즈: 소스별 레스트 보정 쿼터니언을 JSON에 저장한다(한 번 사람이 확인).
  - 본 개수 차이: 소스의 Spine1/Spine2 등을 S1 Chest로 합친다(회전 누적).
  - 스케일·단위: CMU는 `(1.0/0.45)*2.54/100` 배율로 미터 변환 [확인](http://mocap.cs.cmu.edu/faqs.php).
  - 발 미끄러짐: bake 후 접지 프레임을 검출하고(발 높이 < 임계값, 속도 ≈ 0) 2본 IK로 고정한다 → 자동화할 수 있으나 갤러리 검수가 필요하다.
  - 좌우 미러: S1 이름이 Left/Right 쌍이므로 스크립트로 미러 클립을 생성할 수 있다(GK 다이브 L/R 등).

---

## 4. 절차적 바리에이션 (Godot 구현과 드로우콜)

### 4.1 기반 기능 [확인]

- **instance uniform**: `instance uniform vec4 kit_primary : source_color;`처럼 선언하고 `GeometryInstance3D.set_instance_shader_parameter()`로 노드마다 값을 설정한다. **셰이더당 최대 16개, 스칼라·벡터만(텍스처·배열 불가)**. 머티리얼 인스턴스를 늘리지 않으므로 고유 머티리얼에 드는 오버헤드를 피한다 [확인](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shading_language.html).
- **Compatibility 렌더러도 instance uniform 지원**(Godot 4.4, PR #96819, 2024-10-07 머지) [확인](https://github.com/godotengine/godot/pull/96819).
- **자동 인스턴싱은 Forward+ 전용**이고 Mobile·Compatibility에는 없다 [확인](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) → 모바일에서는 선수 1명이 최소 1드로우콜(서피스 수만큼)이다.
- **MultiMesh**: 수천 개 인스턴스를 1드로우콜로 그린다. `use_colors`/`use_custom_data` → 셰이더의 `INSTANCE_CUSTOM`. **Compatibility에서는 커스텀 데이터가 16비트로 패킹**된다. 컬링은 전체 단위이고 블렌드 셰이프는 무시된다 [확인](https://docs.godotengine.org/en/stable/classes/class_multimesh.html).
- 렌더러: 모바일 기본은 **Mobile**, 구형 기기는 **Compatibility**를 권장한다 [확인](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html).

### 4.2 바리에이션 설계 [설계안]

| 요소 | 구현 | 사용하는 instance uniform 슬롯 | 드로우콜 영향 |
|---|---|---|---|
| **유니폼 색·패턴** | 공용 마스크 텍스처 1장(R 주색 / G 보조 / B 3차 / A 고정색) + `kit_primary`, `kit_secondary`, `kit_tertiary`(vec4×3) + `kit_pattern`(int: 단색·세로줄·가로줄·하프·사선·체크) + `kit_pattern_scale`(float) | 5 | 0(모든 선수가 같은 머티리얼) |
| **피부색** | 피부 영역(마스크 A 값 구간) × `skin_tone`(vec4). 팔레트는 데이터로 관리(8~12단계) | 1 | 0 |
| **머리 모양** | 헤어 메시 8~12종을 Head 본에 `BoneAttachment3D`로 부착하고, 선수마다 메시를 교체. 색은 `hair_color` | 1 | **헤어 메시 1개당 +1드로우콜**. 대안: 헤어를 몸 메시에 합쳐 굽기(헤어별 몸 메시 변형 8~12종) → 드로우콜 +0, 메모리 증가 |
| **등번호** | **비트맵 숫자 아틀라스**(0~9, 16×16px 셀, 1장) + `number`(int 0~99) → 셰이더가 등·반바지 UV 영역에서 두 자리를 샘플. 레트로 해상도에서는 SDF보다 비트맵이 더 선명하다 [추정] | 1 | 0 |
| **이름(등)** | 1998풍이면 이름을 생략할 수 있다. 넣는다면 문자 아틀라스 + 8글자 인덱스를 ivec4 2개에 패킹 | 2 | 0 |
| **체형** | (a) 생성 시 3~5개 체형 메시를 굽기(권장) 또는 (b) 본 스케일(`Skeleton3D.set_bone_pose_scale`)로 런타임 조정 | 0 | (a) 메시 종류만 늘어남, 드로우콜 동일 |
| GK·심판 변형 | `kit_variant`(int)로 장갑·소매 영역 처리 | 1 | 0 |
| 팀 엠블럼 | **사용하지 않는다**(국가명만 쓰고 엠블럼은 자체 제작 원칙). 쓴다면 자체 제작 엠블럼 아틀라스 + `emblem_id` | (1) | 0 |

- 합계 약 **12/16 슬롯** → 여유 4.
- **드로우콜 예산 [추정]**: 선수 22명 + 심판 3명 = 25 × (몸 1 + 헤어 1) = **약 50**. 공·골대·피치·스탠드·관중 MultiMesh·광고판·HUD를 더하면 **약 70~90**. 이 수준이면 모바일에서 감당할 만하다. 헤어를 몸에 합치면 약 45~65까지 줄어든다.
- **데이터**: `teams.json`(국가명, kit 색 3개, 패턴, GK 색, 피부 팔레트 분포, 헤어 분포, 선수 이름은 자체 생성) → 런타임에 `set_instance_shader_parameter`로 적용. **팀 추가가 데이터 작업만으로 끝난다.**
- 실제 대표팀 유니폼 디자인(고유 패턴·엠블럼·스폰서)을 재현하지 않는다. 국가 상징색 조합은 쓰되 패턴을 일부러 바꾸는 규칙을 검증 스크립트에 넣는다 [설계안](예: 실제 홈 킷 패턴과 같은 패턴 ID 금지 목록).

---

## 5. Blender Python 자동 생성

### 5.1 버전·헤드리스 실행

- **Blender 현행 LTS: 5.2 LTS**(2026-07-14 출시, 2028-07까지 지원) [확인-2차](https://www.blender.org/releases/5-2/)(공식 페이지는 403이라 검색 요약과 endoflife.date로 확인). Python API 문서의 현행 버전은 5.3 [확인](https://docs.blender.org/api/current/bpy.ops.export_scene.html). → **5.2 LTS로 고정**하고 CI 이미지에 버전을 박아 둔다 [설계안].
- CLI [확인](http://web.archive.org/web/20261203182210/https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html):
  - `-b, --background`: UI 없이 실행
  - `-P, --python <filepath>`: 스크립트 실행
  - `--python-exit-code <code>`: 스크립트 예외 시 종료 코드 지정 → CI 실패 판정에 필수
  - `--factory-startup`: 사용자 설정 무시 → 재현성 확보
  - 권장 형태: `blender -b --factory-startup --python-exit-code 1 -P tools/gen_player.py -- --seed 42 --out out/p042.glb` [설계안]

### 5.2 glTF 내보내기 옵션 (`bpy.ops.export_scene.gltf`) [확인](https://docs.blender.org/api/current/bpy.ops.export_scene.html)

| 옵션 | 권장값 [설계안] | 이유 |
|---|---|---|
| `export_format` | `'GLB'` | 단일 파일 |
| `export_animation_mode` | `'ACTIONS'`(선택지: ACTIONS / ACTIVE_ACTIONS / BROADCAST / NLA_TRACKS / SCENE) | 액션마다 별도 glTF 애니메이션 |
| `export_frame_step` | 클립 메타데이터(2~4) | 60fps 원본을 15~30fps로 샘플링 |
| `export_force_sampling` | `True` | 리타깃 결과를 확실하게 bake |
| **`export_sampling_interpolation_fallback`** | **`'STEP'`** | **레트로 "스테핑"을 익스포트 단계에서 구현**(LINEAR / STEP) |
| `export_optimize_animation_size` | `True` | 중복 키 제거 |
| `export_def_bones` | `True` | 디폼 본만 내보냄. Godot 문서도 셰이프 키가 있으면 필수라고 명시 [확인](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) |
| `export_influence_nb` | `2`~`4` | 모바일 스키닝 비용. 세그먼트형 메시는 1~2 |
| `export_apply` | `True`(셰이프 키가 없을 때만) | 모디파이어 적용. 셰이프 키 내보내기를 막는다는 경고가 있다 |
| `export_vertex_color` | `'ACTIVE'` 또는 `'NONE'` | 정점 컬러를 마스크로 쓸 경우 |
| `export_extras` | `True` | 커스텀 프로퍼티(클립 루프 여부, 접지 프레임, 라이선스 ID) → glTF extras → Godot 임포트 스크립트에서 읽음 |
| `export_draco_mesh_compression_enable` | `False` | 저폴리라 이득이 작고 임포트 호환성 리스크가 있다 [추정] |
| `export_use_gltfpack` | `False`(기본) | 외부 도구 의존을 피함 |
| `export_reset_pose_bones` | `True` | 액션 사이 포즈 잔여 방지 |
| `export_leaf_bone` | `False` | 리프 본 추가 방지 |

### 5.3 절차적 저폴리 휴머노이드의 실현성 [설계안 + 추정]

| 접근 | 결과 tris | 자동화 | 품질 리스크 | 라이선스 |
|---|---|---|---|---|
| **P1: 세그먼트 리지드**(머리·몸통·상완·전완·손·대퇴·하퇴·발 박스/원기둥을 본 1:1로, 관절만 2본 블렌드) | 300~600 | 100% | 관절 접힘이 각져 보임 → 1998풍에서는 오히려 장점 | 자체 코드, 깨끗함 |
| **P2: 단일 스킨 메시**(스플라인 단면을 로프트해 몸 전체 생성, 정점 그룹을 생성 시 지정) | 500~900 | 100% | 어깨·고관절 변형 검수가 필요하다 | 자체 코드 |
| **P3: MPFB2 베이스 + 데시메이트** | 원본 약 13k(추정) → 800~1,500으로 감량 | 95%(스크립트 API 사용) | 데시메이트 후 실루엣 붕괴, UV 재배치 필요 | 에셋 CC0, 출력물 무권리 주장 [확인](https://raw.githubusercontent.com/makehumancommunity/mpfb2/master/LICENSE.md). 애드온 코드 GPLv3(게임에 포함하지 않으므로 무관 [추정]) |
| P4: Quaternius Universal Base Characters + 데시메이트 | 13k → 800~1,500 | 90% | P3와 같음 | CC0 [확인](https://quaternius.com/packs/universalbasecharacters.html) |

- **권고**: **P2를 주력**으로 하고 P1을 대안으로 둔다. P3는 "자연스러운 체형 비율"이 필요할 때 **비율 데이터만 추출하는 레퍼런스**로 쓴다(MPFB2의 `rig.game_engine.json`·`rig.mixamo.json` 등 리그 정의가 CC0 에셋이므로 본 위치 비율을 참고할 수 있다 [확인](https://github.com/makehumancommunity/mpfb2)).
- 생성 파라미터(시드 기반): 키(170~192cm), 체형 3~5종, 머리 형태 4종, 헤어 8~12종, 피부 팔레트 인덱스, 등번호 → `players.json`
- 자동 검증(헤드리스): tris ≤ 900, 본 = 22, 영향 본 ≤ 2, 텍스처 ≤ 128px, UV가 고정 레이아웃 영역 안, 턴테이블 4방향 PNG 렌더(Workbench) → 갤러리 HTML 생성 → **사람은 갤러리만 본다.**

---

## 6. Godot 자동 임포트

| 기능 | 내용 | 근거 |
|---|---|---|
| 권장 포맷 | **glTF 2.0(.glb)**. `.blend` 직접 임포트는 모든 팀원·CI에 Blender 설치가 필요하다 → **쓰지 않고 GLB만 커밋** [설계안] | [확인](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) |
| 임포트 설정 파일 | `<asset>.import`가 원본 옆에 생기고 VCS에 **커밋**한다. `.godot/`는 커밋하지 않는다 | [확인](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html) |
| `.import` 생성 자동화 | `.import`는 텍스트(INI 유사) 형식이다 [추정] → Python 템플릿으로 BoneMap 경로·FPS·루프·임포트 스크립트 경로를 채워 생성 [설계안] | — |
| 파일 단위 후처리 | **EditorScenePostImport**: `@tool` + `_post_import(scene)`가 씬을 반환. `get_source_file()`로 원본 경로 확인. 임포트 설정의 Custom Script로 지정 | [확인](https://docs.godotengine.org/en/stable/classes/class_editorscenepostimport.html) |
| 프로젝트 전체 후처리 | **EditorScenePostImportPlugin**: `_get_import_options`, `_pre_process`, `_post_process`, `_internal_process` → 모든 GLB에 공통 규칙(머티리얼 교체, 샘플러 Nearest, extras→메타) 적용 | [확인](https://docs.godotengine.org/en/stable/classes/class_editorscenepostimportplugin.html) |
| 이름 힌트 | `-loop`/`-cycle`(애니 루프, 하이픈 없이도 가능), `-noimp`, `-col`, `-colonly`, `-vcol`, `-alpha` 등 | [확인](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html) |
| 애니 라이브러리 | 임포트 모드를 **Animation Library**로 지정 → AnimationPlayer가 참조하는 공유 라이브러리. FPS 설정(30 이상은 이득이 작음), Trimming, Remove Immutable Tracks | [확인](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html) |
| CI | `--headless`(= `--display-driver headless --audio-driver Dummy`), **`--import`: "에디터를 시작해 임포트를 마친 뒤 종료, `--editor`와 `--quit`를 포함"**, `--export-release <preset> <path>` | [확인](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) |
| CI 주의 | `--import`는 실패해도 **종료 코드 0**인 경우가 보고됐다(4.5 이상에서 스크립트 오류 무출력 등) | [확인-2차](https://forum.godotengine.org/t/things-that-exit-0-in-godot-4-headless-even-though-they-failed-measured-reproducible/145990) |

**CI 단계 [설계안]**
1. `blender -b ... -P build_assets.py` → `assets_out/*.glb` + `manifest.json`(라이선스 ID 포함)
2. `.import` 템플릿 생성(Python)
3. `godot --headless --path . --import` → 로그를 grep해 ERROR가 있으면 실패 처리
4. `godot --headless --path . -s tools/validate_assets.gd` → 본 수·클립 이름·트랙 수·tris를 검사하고, 실패 시 `quit(1)`
5. 턴테이블·클립 썸네일 갤러리를 아티팩트로 업로드 → 사람이 검수

---

## 7. 경기장·관중석 절차 생성 [설계안]

| 요소 | 방법 | 비고 |
|---|---|---|
| **피치 라인** | 피치 평면 1장(105×68m) + 스페이셜 셰이더: 월드 XZ 좌표에서 라인 SDF(터치·골라인, 하프라인, 센터서클, 페널티·골에어리어, 페널티 아크, 코너 아크) 계산. 라인 폭 0.12m. `fwidth` 기반 AA는 쓰지 않고 레트로용 하드 에지 | 텍스처 0장 |
| 잔디 줄무늬 | `floor(z / stripe_w)` 짝·홀수로 명도 ±6%. 저해상 렌더에서도 보이게 줄 폭 5~6m | 같은 셰이더 |
| 골대·코너 플래그·벤치 | Blender 스크립트 프리미티브(원기둥·박스). 골망은 알파 시저 텍스처 또는 라인 메시 | — |
| **스탠드 메시** | Blender 스크립트: 경기장 둘레 4면(또는 타원 분할)에 계단 단면을 압출. 파라미터: 층수, 단 높이·깊이, 지붕 유무, 코너 처리(곡면·분리) | 정적 메시 4~8개 |
| **관중** | **MultiMesh 쿼드 빌보드**(스탠드 좌석 위치에 인스턴스 배치). `INSTANCE_CUSTOM`에 (스프라이트 셀 인덱스, 응원 위상, 팀 색 인덱스)를 넣어 셰이더로 2~4프레임 흔들기. 관중 스프라이트 시트는 자체 픽셀 아트 또는 절차 실루엣 | **수천 명을 1~2드로우콜**로 [확인](https://docs.godotengine.org/en/stable/classes/class_multimesh.html). Compatibility에서는 커스텀 데이터가 16비트라 인덱스 범위에 주의 |
| 관중 반응 | 골·찬스 이벤트 → 셰이더 uniform `crowd_excite`(0~1)로 흔들림 진폭·속도 변경 | 노드 조작 없음 |
| **광고판** | 박스 띠 메시 + **가상 브랜드 아틀라스**(자체 로고 16~32종). UV 스크롤로 LED 보드 흉내 | **실존 브랜드 금지**. 가상 브랜드 이름은 상표 검색을 자동 점검 목록에 넣는다 |
| 스카이·조명탑 | 그라디언트 셰이더 하늘 + 조명탑 저폴리 메시 + 빌보드 글로 | 실시간 그림자 없음(블롭 섀도) |
| 국가별 경기장 바리에이션 | `stadiums.json`: 스탠드 형태·색·지붕·관중 밀도·광고판 세트 | 데이터만으로 추가 |

**MultiMesh 컬링 주의**: 인스턴스 단위 컬링이 없으므로 관중을 **스탠드 면(4~8개)마다 MultiMesh로 나눠** 화면 밖 면이 통째로 컬링되게 한다 [설계안].

---

## 8. 필살기 이펙트: 코드 기반 생성

### 8.1 렌더러별 파티클 지원 [확인]

| 기능 | Forward+ | Mobile | **Compatibility** | 근거 |
|---|---|---|---|---|
| GPUParticles3D | ○ | ○ | **○**(Godot 4.0부터, PR #68426 "Add GPUParticles to the OpenGL3 renderer", 2022-11-15 머지) | [확인](https://github.com/godotengine/godot/pull/68426) |
| **파티클 트레일** | ○ | ○ | **×** | [확인](https://docs.godotengine.org/en/stable/tutorials/3d/particles/trails.html) |
| `emit_particle()` | ○ | ○ | **×** | [확인](https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html) |
| 파티클 SDF 충돌 | ○ | ○ | × | [확인](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) |
| 3D 텍스처 기반 플로 필드·충돌 | ○ | ○ | ×(GLES3 백엔드 `MAX_3D_TEXTURES = 0`) | [확인-2차](https://remotebranch.eu/Stowage/godot/src/commit/c69b14e96e3191622c06aa1e98c7f15f1fc895d4/drivers/gles3/storage/particles_storage.h) |
| CPUParticles3D | ○ | ○ | ○ | 구형 기기·모바일 호환이 넓다. 다만 **신규 기능 추가는 중단됐다** [확인](https://godotengine.org/article/progress-report-state-of-particles/) |

- 구형 Android 일부 기기에서 GPU 파티클이 멈춤을 일으킨다는 사용자 보고가 있다 [확인-2차](https://forum.godotengine.org/t/gpu-particles-cause-game-freezing-in-some-android-devices/110569) → 기기 품질 단계에 따라 **CPUParticles3D로 대체할 수 있는 구조**로 만든다(`GPUParticles3D`↔`CPUParticles3D` 변환 기능 존재 [확인](https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html)).

### 8.2 레트로 필살기 이펙트 구성 [설계안]

**원칙**: 트레일·충격파·잔상은 **파티클 트레일 대신 메시 + 셰이더로 구현**한다. 그러면 세 렌더러 모두에서 같은 결과가 나온다.

| 이펙트 | 구현 | 비용 |
|---|---|---|
| **공 궤적 트레일** | 공 위치 링버퍼(8~16개)로 매 프레임 리본 `ImmediateMesh`/`ArrayMesh`를 갱신하거나, 정점 셰이더가 uniform 배열에서 위치를 읽는 고정 스트립 메시. 색 그라디언트 + 가산 블렌드, 폭은 나이에 따라 감소 | 1드로우콜 |
| **충격파(킥 임팩트)** | 바닥 데칼 쿼드 1장 + 링 SDF 셰이더(`abs(length(uv)-r(t)) < w`), 반지름·알파를 시간으로 애니메이션 | 1드로우콜 |
| **화면 왜곡 충격파** | Forward+/Mobile: 화면 텍스처 샘플 굴절. **Compatibility에서는 생략**하고 화면 흔들림 + 플래시로 대체 | 렌더러별 분기 |
| **잔상(애프터이미지)** | 선수 스켈레톤 포즈를 N프레임 간격으로 스냅샷 → 같은 메시를 단색 언릿 + 알파 페이드 머티리얼로 3~4개 복제 표시(`Skeleton3D` 포즈 복사) | 잔상 1개당 +1드로우콜(필살기 중에만) |
| **기(氣) 오라** | 선수 메시에 노멀 방향 팽창 + 프레넬 + 노이즈 스크롤 셰이더 패스(next_pass) | +1드로우콜 |
| 불꽃·번개 공 | 공 자식으로 **빌보드 스프라이트 시트**(4~8프레임 픽셀 아트, 자체 제작 또는 절차 생성) + 소량 파티클(GPU 또는 CPU, 32~64개) | 1~2드로우콜 |
| **레트로 질감** | 모든 이펙트 셰이더에 **포스터라이즈(색 단계 4~8)**, **오더드 디더 알파**(알파 블렌드 대신 알파 시저 + 4×4 Bayer → 정렬 문제 해소, 모바일 오버드로 감소), **시간 양자화** `floor(TIME*12)/12`(12fps 스테핑) | 거의 0 |
| 컷인·속도선 | HUD 레이어(2D)에 절차 속도선 셰이더 + 선수 실루엣 렌더(SubViewport) | 2D |

- 필살기 정의는 `specials.json`(트레일 색, 충격파 반지름, 잔상 수, 스프라이트 시트 ID, 카메라 연출 ID)으로 관리하고, 이펙트 씬은 데이터를 읽어 조합한다 → **필살기 추가가 데이터 작업이 된다.**
- 원작 필살기의 연출·이름·색 조합을 그대로 따라 하지 않는다(오리지널 필살기 설계 문서 기준).

---

## 9. 최종 권고: "사용자 수작업 0"에 가까운 조합

### 9.1 비교 (비용은 조회일 2026-12-15 기준이며 세금 별도)

| 항목 | **A안: 완전 CC0 + 자체 생성** | **B안(권장): 절차 메시 + CC0 + 유료 축구 모션 1팩 + Meshy 보조** | **C안: 구매 에셋 중심** |
|---|---|---|---|
| 선수 메시 | 절차 생성 P2(§5.3) | 절차 생성 P2 | Fab PS1-Style Soccer Team(₩19,850) + S1 리타깃 |
| 범용 모션 | Quaternius UAL1 Pro(US$9.99) + UAL2 + KayKit | 같음 | 같음 |
| 축구 모션 | CMU 킥 + **자체 키포즈 생성**(헤딩·슬라이딩·GK 다이브·스로인) | **유료 팩 1개**(후보: Unity AA Soccer Player US$67.99 또는 Football Animations Pack US$38. 목록 확인 후 결정) + 부족분은 Meshy 유료(프리셋·T2M) 또는 키포즈 생성 | 유료 팩 2개 이상 + Meshy |
| PoC 단계 | 같음 | Mixamo로 빠르게 검증(출시판에서는 제거) | Mixamo |
| 예상 직접 비용 | **약 US$10~30** | **약 US$80~200 + Meshy 구독 기간분**(Pro US$20/월은 PART 0 기준 [확인], 이번 조회에서 가격 페이지 숫자는 미확인) | **약 US$150~400 + Meshy** |
| 라이선스 청결도 | **최상**(CC0 + 자체 + CMU 조건 단순) | 상(Fab/Unity EULA, Meshy 유료 Private) | 중(팩마다 조건 확인, AI 생성 팩 리스크, 추출 수작업) |
| 레트로 품질 | 중~상(키포즈 스테핑이 오히려 1998 감성에 맞을 수 있다 [추정]) | **상** | 상(메시가 통일되지 않을 위험) |
| 자동화율 [추정] | 85~90%(키포즈 정의는 사람이 데이터로 입력) | **90~95%**(구매·다운로드 1~2회, Meshy API는 자동) | 75~85%(UE/Unity 추출, 소스마다 본 매핑) |
| 서비스 의존 | 없음 | Meshy(대체 가능) | 판매처 여러 곳 |
| 리스크 | 축구 모션 품질이 키포즈 설계 역량에 달렸다 | Meshy T2M 품질 미검증 | AI 생성 팩(Maxdesign-3D) 연쇄 라이선스, 팩 판매 중단(AA Mega 사례) |

**권고: B안.** 예산이 0에 가까워야 하면 A안으로 시작하고, PoC에서 축구 모션 품질이 부족하다고 판정될 때 B안으로 올린다(파이프라인은 같고 소스만 추가). C안은 "메시 통일성"과 "추출 수작업" 때문에 권하지 않는다.

### 9.2 B안 파이프라인 [설계안]

```
[데이터]  players.json · teams.json · stadiums.json · specials.json · clips.json · licenses.json
   │
[1] bpy: 선수 메시 생성(P2) → S1 스켈레톤 + 정점 그룹                  자동
[2] bpy: 모션 소스 임포트(UAL·KayKit·CMU·유료 팩·Meshy API 결과)        자동(유료 팩 다운로드만 1회 수동)
[3] bpy: bonemap JSON → S1 리타깃 → 발 고정 → 미러 → bake               자동
[4] bpy: 키포즈 JSON → 축구 전용 클립 생성(헤딩·GK 다이브 등 부족분)     자동(키포즈 정의는 데이터)
[5] bpy: glTF 내보내기(STEP 보간, frame_step) + extras(라이선스 ID)      자동
[6] bpy: 검증(tris·본·영향·UV·클립명·라이선스 매니페스트 누락) + 갤러리  자동 → 사람 검수 👁
[7] py: .import 템플릿 생성 → godot --headless --import → 검증 스크립트  자동
[8] Godot 런타임: instance uniform 바리에이션, MultiMesh 관중, 셰이더 이펙트   데이터
```

### 9.3 현실적으로 남는 수작업

| # | 작업 | 빈도 | 줄이는 방법 |
|---|---|---|---|
| 1 | **아트 디렉션 확정**(체형 비율, 팔레트, 헤어 8~12종 실루엣, 등번호 글꼴) | 초기 1회 + 조정 | 파라미터 슬라이더용 갤러리를 생성해 사람은 고르기만 한다 |
| 2 | **라이선스 원문 확인과 구매**: 유료 축구 팩 1개(클립 목록 확인), Fab 리스팅 라이선스 종류, Meshy 약관(출력물·AI 조항), 100STYLE 원문, CGTrader 리스팅 원문 | 소스 추가 시 | `licenses.json`에 원문 URL·조회일·Territory·AI 조항을 기록하고 검증 스크립트가 누락을 막는다 |
| 3 | 유료 팩 다운로드(1~2회), Mixamo PoC 클립 다운로드(약 10개) | 1~2회 | Mixamo는 PoC에만 쓴다 |
| 4 | **축구 키포즈 정의**(헤딩·GK 다이브 고·저·좌·우, 슬라이딩, 스로인, 발리): 포즈당 3~6개 키를 JSON으로 | 클립당 1회 | 유료 팩·Meshy로 채운 만큼 줄어든다 |
| 5 | **갤러리 검수**: 웨이트 깨짐, 발 미끄러짐, 관통, 스테핑 리듬 | 빌드마다 몇 분 | 자동 지표(발 속도, 관통 거리)로 의심 클립만 표시 |
| 6 | **실기기 가독성 검수**: 22명 식별, 색약 시뮬레이션, 등번호 판독 | 팀·킷 추가 시 | 색 대비 자동 검사(ΔE, 색약 시뮬레이션)로 1차 필터 |
| 7 | 관중 스프라이트·가상 브랜드 로고·필살기 스프라이트 시트의 **최종 미감 승인** | 초기 1회 | 절차 생성 후 선택만 |
| 8 | 가상 브랜드명·선수 이름 생성 결과의 **실존 상표·인명 충돌 점검** | 생성 시 | 자동 검색 + 사람 최종 확인 |
| 9 | Godot `--import`가 종료 코드 0으로 실패를 숨기는 문제의 로그 검사 규칙 유지 | 엔진 업데이트 시 | 버전 고정 |

---

## 10. 사용 보류·금지 목록 (조회일 2026-12-15)

| 대상 | 판정 | 근거 |
|---|---|---|
| Hunyuan3D 2.1, **HY-Motion 1.0** | **금지** | 한국을 적용 지역에서 제외하고 지역 밖 Output 사용 금지 [확인](https://raw.githubusercontent.com/Tencent-Hunyuan/HY-Motion-1.0/master/License.txt) |
| AMASS / HumanML3D 기반 T2M(MoMask 등) | **보류** | AMASS 비상업, 상업용 학습 금지 [확인](https://amass.is.tue.mpg.de/license.html) |
| Bandai Namco Motion Dataset, Ubisoft LaFAN1 | **금지** | CC BY-NC, CC BY-NC-ND [확인](https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset) [확인](https://github.com/ubisoft/ubisoft-laforge-animation-dataset) |
| Rokoko 무료 모션(12 Free Sports 포함) | **보류** | 계정 기간 한정 라이선스(§5.1) [확인](https://www.rokoko.com/studio-term-of-use) |
| ActorCore | **보류** | 게임 대량 배포 조건이 출처마다 다르다 [확인-2차](https://www.reallusion.com/license/content.html) |
| Plask | **보류** | 현행 상용 약관 미확인 |
| DeepMotion Freemium | **금지**(유료 플랜만 가능) | 개인·비상업 [확인](https://deepmotion.com/faq) |
| Meshy 무료 플랜 출력 | 조건부(CC BY 표기). **출시판은 유료 플랜만** | [확인](https://docs.meshy.ai/en/webapp/pricing) |
| CMU 4TU 변환본 | **금지** | CC BY-NC(PART 0) |
| Fab "Ultimate Soccer-Football Motion Set" | **보류** | "Generated with AI: Yes" → 생성 도구 확인 전 [확인](https://www.fab.com/listings/a273e2ac-554f-4d90-b0ed-9ac4b9cb65b0) |
| CGTrader 리스팅 2건 | **보류** | 페이지 원문 미열람 |
| Gumroad 무료 축구 mocap(Anderson Rohr) | **보류**(PART 0 유지) | 라이선스 미표기 |
| Sketchfab "Ukrainian football player.01" 텍스처 | **사용 금지**(메시 참고만) | 실제 대표팀 유니폼 모방 가능성 [추정] |

---

## 11. 다음 회차 확인 과제

1. OpenGameArt 축구 캐릭터 검색(403 → Wayback 사용).
2. Meshy Pro·Studio 현행 월 가격과 Terms of Service의 출력물·AI 조항 원문. Text to Motion 크레딧 단가. 외부 메시 업로드 → 리깅 API 가능 여부.
3. 유료 축구 팩 후보(Unity AA Soccer Player, Football Animations Pack)의 **클립 목록**과 GK 다이브 포함 여부(판매자 문의).
4. Godot 4.8에서 Mixamo `mixamorig:` 본의 SkeletonProfileHumanoid 자동 매핑 성공률(PoC에서 실측).
5. Godot `.pck` 암호화 설정이 TurboSquid·CGTrader의 "추출 방지" 요건을 충족하는지 법무 의견.
6. Blender 5.2 LTS 공식 릴리스 페이지 원문(403 → Wayback).
7. 100STYLE 라이선스 원문 직접 열람.

---

## 12. 출처 (조회일 2026-12-15)

**모델·마켓**
- Fab EULA: https://www.fab.com/eula
- Fab 리스팅: https://www.fab.com/listings/3117a193-2fa2-488c-aedb-a31856773d55 , https://www.fab.com/listings/577ccb6e-afac-4c05-9ac1-250ba013a5ef , https://www.fab.com/listings/a273e2ac-554f-4d90-b0ed-9ac4b9cb65b0 , https://www.fab.com/listings/d55b01a5-2224-4257-b250-15af6a7e8c21
- Fab 티어 기준(포럼 인용): https://forums.unrealengine.com/t/quick-question-on-fab-license-pricing/2030125
- Superhive: https://superhivemarket.com/products/soccer-players-low-poly-rigged-animated
- CGTrader 약관: https://www.cgtrader.com/pages/terms-and-conditions
- TurboSquid Royalty Free License: https://blog.turbosquid.com/royalty-free-license/
- Sketchfab: https://sketchfab.com/3d-models/king-football-player-2141b7427c5a4b84b9dd9851a4a5d5ce , https://sketchfab.com/3d-models/young-boy-football-player-low-poly-6c8024d0c1d4481b8c32d5f4cd8d2292 , https://sketchfab.com/3d-models/ukrainian-football-player01-679ffd65b3fd4e6498d28a47048c2f24 (Sketchfab 공개 검색 API로 조회)
- Poly Pizza: https://poly.pizza/search/soccer
- Kenney: https://kenney.nl/assets/animated-characters-3
- Quaternius: https://quaternius.itch.io/universal-animation-library , https://quaternius.com/packs/universalanimationlibrary.html , https://quaternius.com/packs/universalanimationlibrary2.html , https://quaternius.com/packs/universalbasecharacters.html
- KayKit: https://kaylousberg.itch.io/kaykit-character-animations
- Unity: https://unity.com/legal/as-terms , https://support.unity.com/hc/en-us/articles/34387186019988-Can-I-use-assets-from-the-Asset-Store-with-other-engines , https://assetstore.unity.com/packages/3d/animations/aa-soccer-mega-animations-pack-241419 , https://assetstore.unity.com/packages/3d/animations/aa-soccer-player-animations-package-237656 , https://assetstore.unity.com/packages/3d/animations/football-animations-pack-241444 , https://assetstore.unity.com/packages/3d/animations/studio33-interactive-soccer-8-210013

**모션**
- Mixamo FAQ(Wayback 2026-12-07): http://web.archive.org/web/20261207132729/https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html
- Mixamo 장애 보고: https://community.adobe.com/questions-696/mixamo-down-589830
- CMU: http://mocap.cs.cmu.edu/ , http://mocap.cs.cmu.edu/faqs.php , http://mocap.cs.cmu.edu/search.php?subjectnumber=%25&motion=soccer
- Rokoko: https://www.rokoko.com/studio-term-of-use , https://www.rokoko.com/mocap/free-mocap-assets , https://rokoko.com/resources/rokoko-mocap-12-free-sports-animations
- Reallusion: https://www.reallusion.com/license/content.html
- Meshy: https://docs.meshy.ai/en/webapp/pricing , https://docs.meshy.ai/en/webapp/guides/animate , https://www.meshy.ai/animation-library , https://docs.meshy.ai/api/animation-library.md
- DeepMotion: https://deepmotion.com/faq
- Plask: https://plask.ai/pricing
- MoMask: https://github.com/EricGuo5513/momask-codes / AMASS: https://amass.is.tue.mpg.de/license.html
- HY-Motion: https://raw.githubusercontent.com/Tencent-Hunyuan/HY-Motion-1.0/master/License.txt
- Bandai Namco: https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset / LaFAN1: https://github.com/ubisoft/ubisoft-laforge-animation-dataset / 100STYLE: https://ianxmason.github.io/100style

**Blender·MPFB**
- Blender CLI(Wayback 2026-12-03): http://web.archive.org/web/20261203182210/https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html
- glTF 내보내기 API: https://docs.blender.org/api/current/bpy.ops.export_scene.html
- Blender 5.2 LTS: https://www.blender.org/releases/5-2/ (403, 검색 요약), https://endoflife.date/blender
- Blender 리타깃 애드온: https://extensions.blender.org/add-ons/retarget/ , https://extensions.blender.org/add-ons/humanoid-remap-studio/ , https://github.com/anasrar/ReNim
- MPFB2: https://github.com/makehumancommunity/mpfb2 , https://raw.githubusercontent.com/makehumancommunity/mpfb2/master/LICENSE.md

**Godot (문서 버전 4.8)**
- 릴리스 아카이브: https://godotengine.org/download/archive/
- 리타깃: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html
- SkeletonProfileHumanoid: https://docs.godotengine.org/en/stable/classes/class_skeletonprofilehumanoid.html
- 셰이딩 언어(instance uniform): https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shading_language.html
- PR #96819(Compatibility instance uniform): https://github.com/godotengine/godot/pull/96819
- 3D 성능 최적화: https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html
- MultiMesh: https://docs.godotengine.org/en/stable/classes/class_multimesh.html
- 렌더러 개요: https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html
- 파티클: https://docs.godotengine.org/en/stable/tutorials/3d/particles/index.html , https://docs.godotengine.org/en/stable/tutorials/3d/particles/trails.html , https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html , https://github.com/godotengine/godot/pull/68426 , https://godotengine.org/article/progress-report-state-of-particles/
- 임포트: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html , https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html , https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html , https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html
- 임포트 스크립트: https://docs.godotengine.org/en/stable/classes/class_editorscenepostimport.html , https://docs.godotengine.org/en/stable/classes/class_editorscenepostimportplugin.html
- CLI: https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html
- CI 종료 코드 이슈: https://forum.godotengine.org/t/things-that-exit-0-in-godot-4-headless-even-though-they-failed-measured-reproducible/145990
- 3D 텍스트(Label3D·MSDF): https://docs.godotengine.org/en/stable/tutorials/3d/3d_text.html
