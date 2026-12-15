# D. 에셋 파이프라인 조사 (Item 12 · 13) — PART 0 초안

- 작성 역할: Technical Artist / Asset Pipeline Lead
- 작성일 / 출처 접근일: 2026-12-15 (모든 URL 접근일 동일)
- 범위: 상용 가능한 3D 선수 모델·애니메이션 소스(Item 12), AI·스크립트 기반 자동 에셋 생성(Item 13), 자동화 파이프라인 제안, 레트로 룩 기법
- 태그 규칙: **[확인]** 공식/1차 출처 확인 (URL 병기) / **[추정]** 2차 출처·경험 기반 추론 / **[설계안]** 본 팀 제안
- 원칙: 원작(Tecmo World Cup '98) 에셋·로고·선수 이름·폰트·사운드는 일절 사용하지 않는다. 라이선스가 불명확하면 "법무 리스크"로 표시하고 사용 보류.
- 주의: 이 문서는 법률 자문이 아니다. 출시 전 법무 검토를 받아야 한다.

---

## 0. 요약 (TL;DR)

1. **1순위 소스: CC0 (Quaternius, KayKit, Kenney)**. 상용 가능, 출처 표기 의무 없음, glTF/GLB 제공. 단 **축구 전용 모션(킥·헤딩·슬라이딩·GK 다이브)은 CC0 팩에서 찾지 못함** [확인: 팩 페이지에 해당 모션 없음].
2. **축구 모션 공급원**: (a) Mixamo(무료, 상용 게임 사용 가능, 원본 파일 재배포 금지; 공식 FAQ는 직접 열리지 않아 Adobe 커뮤니티 FAQ로 확인) 또는 (b) 유료 팩(Unity AA Soccer 등 $68~$110, Unity EULA는 타 엔진 사용 여부를 명시하지 않음 → 리스크), (c) Fab Standard License 팩(타 엔진 사용이 명시적으로 허용됨).
3. **AI 3D 생성**: 레트로 저폴리 리그 캐릭터라면 "AI 생성 → 리토폴로지·리그"보다 **Blender bpy 절차적 저폴리 휴머노이드 + 공용 리그**가 더 통제하기 쉽고 라이선스도 깨끗함 [설계안]. AI 생성은 소품·트로피·관중 같은 정적 메시에 한정 권장.
4. **Hunyuan3D 오픈 모델은 라이선스상 대한민국·EU·UK가 적용 영역에서 제외됨** [확인] → 한국 팀은 **사용 금지** 권고.
5. **팀 바리에이션은 텍스처를 늘리지 않고 셰이더 파라미터로 처리**(유니폼 1~3색 + 등번호 아틀라스) [설계안].
6. **오디오**: Kenney CC0 / Freesound CC0 필터 / ElevenLabs SFX(유료 플랜 + 게임 내장만 가능, 단독 재배포 금지) [확인].

---

## 1. Item 12 — 상용 가능한 3D 선수 모델 / 애니메이션 소스

### 1.1 소스 비교표

| 소스 | 라이선스 | 상용 게임 | 출처 표기 | 엔진 무관 / 포맷 | 축구 전용 모션 (킥/헤딩/슬라이딩/GK 다이브/세리머니) | 비고 | 태그 |
|---|---|---|---|---|---|---|---|
| **Mixamo** (Adobe) | Adobe 이용약관 + Mixamo FAQ (전용 라이선스) | 가능: "unlimited commercial or non commercial use", YES 칸에 Video Games 명시 | 불필요 | FBX/DAE 다운로드. 엔진 무관 (Blender에서 glTF로 변환) | 축구 관련 클립 다수로 **알려져 있음** (Soccer Header, Goalkeeper Diving Save, Soccer Tackle 등). 공식 클립 목록은 확인 못 함 | **원본 캐릭터·애니 파일 단독 재배포 금지**(게임에 bake해서 포함은 OK), **ML 학습 금지**, "limited duration technology preview" 문구 → 서비스 지속성 리스크. 공식 API 없음(웹 UI 수작업) | 라이선스 [확인] (Adobe 커뮤니티 FAQ, 2022-09-29 게시; helpx 공식 FAQ는 403) / 축구 클립 [추정] |
| **Quaternius – Universal Animation Library (1)** | CC0 | 가능 | 불필요 | FBX / **GLB** / Blend, UE·Godot·Unity 호환 유니버설 휴머노이드 리그 | **없음** (이동·전투·이모트·사망 등 120+ 클립) | Standard 무료(일부), Pro/Source 유료(Source에 .blend 포함) | [확인] quaternius.com |
| **Quaternius – Universal Animation Library 2** | CC0 | 가능 | 불필요 | 동일 리그, 130+ 클립 | **없음** (근접전·파쿠르·농사·낚시 등) | Standard 무료 ≈70%, Source에 .blend | [확인] (2차: 80.lv / itch) |
| **KayKit – Character Animations** (Kay Lousberg) | CC0 | 가능 | 불필요 | Rig_Medium / Rig_Large 기준 133 클립, glTF/FBX 제공 [추정] | **없음** (cheer 같은 범용 클립만 있고 세리머니용으로 전용 가능) | 캐릭터가 치비풍이라 11v11 실루엣에는 부적합할 수 있음 [추정] | 라이선스 [확인] itch.io |
| **Kenney** | CC0 | 가능 | 불필요 (원하면 "Kenney" 표기) | 3D 캐릭터 팩 + glTF | **없음**. "Sports Pack"은 **2D** | 오디오 팩도 CC0 → SFX 소스 | [확인] kenney.nl/support, /assets/sports-pack |
| **Unity Asset Store** (예: AA Soccer Mega Animations Pack $109.99, 248 mocap 클립 / AA Soccer Player Animations $67.99 / Studio33 Interactive Soccer 8) | Unity Asset Store EULA (Standard) | 가능 (제품에 임베드된 형태로만 배포) | EULA상 불필요 [추정] | **비Unity 엔진 사용 가능 여부가 EULA에 명시되지 않음** → 법무 리스크 | 팩마다 다름: AA Mega = 헤딩·GK 킥/캐치 O, GK 다이브 확인 안 됨. AA Player = 태클 O. Studio33 = 슬라이딩 태클·다이빙 헤딩 O | 가격·클립 목록은 바뀔 수 있음 | EULA [확인] unity.com/legal/as-terms / 팩 정보 [확인-2차] 검색 스니펫 |
| **Fab** (Epic, 구 Sketchfab/Marketplace 통합) – Standard License 팩 | Fab Standard License (일부 CC-BY 리스팅도 있음) | 가능 | Standard는 불필요 / CC-BY는 필요 | **"usage is not limited to Unreal Engine"** 명시 | 리스팅마다 다름. 예: "PS1-Style Soccer Team – 14 Customizable Players"(Blatero Studio, ₩19,850, 760 tris/인, Mixamo 리그, glTF/GLB 포함, **애니메이션 미포함**) | 해당 리스팅은 **라이선스 필드가 비어 있음** → 구매 전 확인 필요. 단독 재배포 금지 | EULA 요약 [확인] fab.com/eula / 리스팅 [확인] |
| **Sketchfab 개별 모델** (CC-BY 등) | 모델별 CC 라이선스 | CC-BY/CC0은 가능, NC는 불가 | CC-BY는 필요 | glTF 기본 | 개별 확인 필요 | 실존 선수·구단 닮은꼴 모델이 많음 → 초상권·상표 리스크 | [추정] |
| **CMU Graphics Lab Mocap DB** | 자체 문구: 연구 무료, "commercially-sold products"에 포함 가능, **데이터 자체 재판매 금지(변환본 포함)** | 가능 (제품에 포함) | 감사 표기 요청 문구 있음 [추정] | BVH/ASF-AMC → Blender 리타깃 필요 | 축구 동작 일부 있음 [추정], 품질·커버리지 제한적 | 원 사이트 TLS 오류로 직접 열람 실패. 2차 변환본(4TU FBX 버전)은 **CC BY-NC 4.0** → 변환본 사용 금지, 원본에서 직접 변환할 것 | [확인-2차] paperswithcode 미러 문구 / 원문 미열람 → 법무 확인 필요 |
| **Rokoko Motion Library / 무료 에셋** | Rokoko 약관 (전문 미확보) | Rokoko 페이지 문구: 게임 포함 상용 사용 가능 | 불명 | Rokoko Studio 경유 FBX/BVH | 스포츠 일부 [추정] | 무료 팩 약관 전문을 확인하지 못함 → 리스크 | [추정] (rokoko.com/mocap/free-mocap-assets 스니펫) |
| **Anderson Rohr 무료 축구 mocap 팩** (Gumroad) | **명시 안 됨** | 불명 | 불명 | Rokoko / iClone / UE5 Manny 리그 | 드리블·저글링·킥·GK 세이브·수비 (약 3분 분량) | 라이선스 불명 → **사용 보류(법무 리스크)** | [확인] 80.lv 기사 / 라이선스 [불명] |

### 1.2 Item 12 결론 [설계안]

- **메시·기본 모션**: Quaternius UAL 1/2(CC0) 리그를 **사내 표준 스켈레톤**으로 채택하면 엔진 3종 모두 대응되고 라이선스가 가장 깨끗하다.
- **축구 전용 모션**: PoC에서는 Mixamo로 빠르게 검증한다(원본 FBX는 저장소에 커밋하지 않고, 빌드 산출물에 bake된 형태로만 배포; 사내 비공개 저장소는 "팀원 공유"로 해석 가능 [추정]). 출시판은 (a) Fab Standard License 축구 모션 팩 구매, 또는 (b) Blender에서 키프레임 수작업 또는 스크립트 생성 중 선택한다. 저폴리·저프레임(15~20fps 샘플링) 룩이면 키프레임 애니로도 충분하다 [추정].
- **Unity Asset Store 팩**은 엔진을 Unity로 확정하지 않는 한 보류한다(비Unity 엔진 사용이 EULA에 명시되지 않음).
- **세 소스 리그 혼용 시 리타깃 비용**이 생긴다 → 스켈레톤을 하나(Quaternius 유니버설 또는 Mixamo 표준 본 이름)로 고정하고 나머지는 모두 그 스켈레톤으로 리타깃한다.

---

## 2. Item 13 — AI·스크립트 기반 자동 에셋 생성

### 2.1 AI 3D 생성 도구 비교표

| 도구 | 형태 | 출력물 라이선스 / 상용 | 저폴리 리그 캐릭터 적합성 | 자동 리깅 | 태그 |
|---|---|---|---|---|---|
| **Meshy** | SaaS (+API) | Free: **CC BY 4.0**, 표기 조건으로 상용 가능 / Pro($20/월)·Studio($60/월)·Enterprise: Private, 완전 상용. 문서상 "You own the output" (단 2차 출처에 ToS와 충돌 가능성 언급) | 고밀도 삼각형 메시 → 저폴리화(데시메이트/리메시) 필요. 실루엣 일관성(11명 동일 체형) 확보가 어려움 [추정] | Rigging 0 크레딧, Animate 0 크레딧(무료 클립 한정) | 라이선스·가격 [확인] docs.meshy.ai/en/webapp/pricing / 품질 [추정] |
| **Tripo** | SaaS (+API) | **공식 문서 간 서술이 불일치**: Free를 "With attribution, IP는 Tripo 소유"로 적은 곳과 "Non-Commercial"로 적은 곳이 공존. 유료 플랜 + Private 모델에서만 상용 가능하다는 점은 일관됨 | 위와 동일 | 자동 리그 기능 있음 [추정] | 공식 페이지 403 → 자사 블로그 등 [확인-2차] → **Free 사용 금지, 유료만 고려** |
| **Hyper3D Rodin** (Gen-2.5) | SaaS | 상용 라이선스는 **Business 티어에 명시**. Free·Creator 티어의 상용 여부는 출처마다 다름 → 불명확 | 품질 높음, 고폴리 [추정] | 불명 | [추정] (2차 출처만) → 법무 리스크 |
| **Stable Fast 3D** (Stability AI) | 오픈 웨이트, 로컬 실행 | Stability AI Community License: **연매출 US$1M 이하**는 상용 무료, 초과 시 Enterprise 라이선스 필요. 출력물 소유권은 모델 카드에 명시 없음 | 단일 이미지 → UV 언랩·텍스처 메시, "relatively low polygon count". 정적 소품에 적합 [추정] | 없음 | [확인] huggingface.co/stabilityai/stable-fast-3d |
| **TRELLIS.2** (Microsoft) | 오픈 웨이트, 로컬 실행 (CUDA) | 코드·모델 **MIT**. 단 nvdiffrast / nvdiffrec 의존성은 **별도 라이선스**(NVIDIA Source Code License, 비상업 조항이 있다고 알려짐 [추정]) → 추론 파이프라인 상용 사용 시 확인 필요 | GLB + PBR 출력, 고밀도 [추정] | 없음 | [확인] github.com/microsoft/TRELLIS.2 / 의존성 [추정] |
| **Hunyuan3D 2.1** (Tencent) | 오픈 웨이트 | Tencent Hunyuan 3D 2.1 Community License. **"DOES NOT APPLY IN THE EUROPEAN UNION, UNITED KINGDOM AND SOUTH KOREA"**, MAU 100만 초과 시 별도 허가 필요. 출력물 권리는 주장하지 않음 | — | — | [확인] github.com/Tencent-Hunyuan/Hunyuan3D-2.1 LICENSE → **한국 팀 사용 금지** |

**AI 3D 결론** [설계안]: 1998풍 선수(약 300~800 tris, 단색 플랫 셰이딩)는 AI 생성이 오히려 **비효율적**이다(고폴리 생성 → 데시메이트 → 리토폴로지 → 리그 → 웨이트 수정). 선수는 절차적으로 생성하고, AI 3D는 트로피·벤치·카메라맨·광고판 소품 정도로만 제한적으로 쓰며, 유료 플랜 또는 MIT/허용 라이선스 모델만 사용한다.

### 2.2 자동 리깅 옵션

| 도구 | 헤드리스/CLI | 라이선스 | 비고 | 태그 |
|---|---|---|---|---|
| **Blender Rigify** (Blender 내장) | 가능 (`blender -b --python`) | GPL 애드온이지만, 생성된 리그·애니 데이터는 사용자 저작물 [추정] | 게임용으로 쓰려면 DEF 본만 export, 본 수 축소 필요 | [추정] |
| **bpy 자체 스켈레톤 + 자동 웨이트** (`parent_set(type='ARMATURE_AUTO')`) | 가능 | 자체 코드 | 절차적 메시라면 본·정점 그룹을 생성 시점에 직접 지정 → 웨이트 문제를 원천 차단 | [설계안] |
| **Mixamo Auto-Rigger** | **불가** (웹 UI만, 공식 API 없음) | Mixamo 조건 | 수작업 업로드 필요 → 자동화 파이프라인에는 부적합 | [추정] |
| **Reallusion AccuRig 2** | GUI 앱 (Windows) [추정] | 도구 자체는 상용 사용 가능(포럼 스태프 답변). 내보내려면 무료 ActorCore 계정 필요. 자기 캐릭터라면 OK, Reallusion 콘텐츠를 섞으면 별도 Standard/Extended License 필요 | 헤드리스 불가 → 비추천 | [확인-2차] cgchannel / reallusion 포럼 |
| **Meshy Rigging** | API | Meshy 플랜 조건 | AI 메시를 쓸 때만 해당 | [확인] 가격표 |

### 2.3 절차적 선수 생성 (Blender bpy 헤드리스) [설계안]

- 파라메트릭 저폴리 휴머노이드: 박스/실린더 기반 세그먼트(머리·몸통·상완·전완·대퇴·하퇴·발)를 본 1:1로 붙이는 **"세그먼트 리지드 + 관절 블렌드"** 구조(PS1/ST-V 시대 방식). 목표 300~600 tris.
- 파라미터: 키·체형(마름/보통/건장)·머리 형태 3~5종·헤어 메시 5~8종·피부톤(정점 컬러). 시드값만으로 22명+심판 3명을 결정적으로 생성.
- 본 이름은 채택한 표준 스켈레톤(Quaternius 유니버설 또는 Mixamo 명명)과 일치시킨다 → 애니메이션 리타깃 없이 그대로 공유.
- UV: 몸통 앞뒤·소매·반바지·양말 영역을 **고정 UV 레이아웃**에 배치 → 셰이더 마스크로 팀 색상 적용.
- 출력: `bpy.ops.export_scene.gltf(export_format='GLB', export_animations=True, ...)` → 엔진 3종 공통.

### 2.4 팀 바리에이션: 텍스처 대신 셰이더 파라미터 [설계안]

- **기본 텍스처 1장**(예: 64×64~128×128, 인덱스 마스크): R = 주색 영역, G = 보조색 영역(소매·라인), B = 3차색(양말·바지), A = 피부/고정색.
- 머티리얼 유니폼: `primary`, `secondary`, `tertiary`, `pattern_id`(단색/세로줄/가로줄/하프), `number`(0~99), `name_hash`.
- **등번호**: 0~9 숫자 아틀라스 1장(비트맵 폰트, 자체 제작 또는 CC0/OFL 폰트에서 래스터화) + 셰이더에서 두 자리 샘플. 등과 반바지 UV 영역에 투영.
- **GK**: 같은 메시, `kit_variant=GK`로 장갑 색 영역만 추가.
- 엔진별 구현: Godot `ShaderMaterial` 인스턴스 유니폼 / Unity `MaterialPropertyBlock` / Unreal Material Instance Dynamic. 모두 드로콜 배칭 유지 가능 [추정].
- 팀 데이터는 JSON(팀명·색 3종·패턴·GK색) → AI 에이전트가 팀 추가를 데이터 작업만으로 처리할 수 있다.
- 주의: 실존 국가대표·클럽 유니폼 디자인과 엠블럼을 그대로 재현하면 상표·트레이드드레스 리스크가 있다. 국가 색 조합은 일반적으로 쓰이지만 엠블럼·스폰서 로고는 금지 [추정, 법무 확인 필요].

### 2.5 경기장 / 피치 생성 [설계안]

- 피치: 105×68m 평면 + 라인 마킹은 **셰이더로 계산**(SDF 라인, 잔디 줄무늬 = `floor(z / stripe_w) % 2`) → 텍스처 0장.
- 골대·코너 플래그·벤치: bpy 프리미티브 스크립트.
- 스탠드: 계단식 박스 메시를 절차적으로 생성하고 관중은 **빌보드 스프라이트 시트**(4~8프레임 루프) 또는 정점 컬러 노이즈 텍스처로 처리(레트로 시대 기법).
- 광고판: 가상 브랜드만 사용(텍스트 아틀라스). 실존 브랜드 금지.
- 스카이박스: 그라디언트 셰이더 또는 저해상 큐브맵 1장.

### 2.6 오디오 / SFX 라이선스

| 소스 | 라이선스 | 상용 | 표기 | 비고 | 태그 |
|---|---|---|---|---|---|
| **Kenney 오디오 팩** | CC0 | 가능 | 불필요 | UI·임팩트 계열. 관중 함성은 부족할 수 있음 [추정] | [확인] kenney.nl/support |
| **Freesound** | 사운드별 CC0 / CC BY / CC BY-NC (+구 Sampling+) | CC0·CC BY 가능, **BY-NC 불가** | CC BY는 필요 | 검색 라이선스 필터 있음 → **CC0만 사용**하도록 파이프라인에서 메타데이터 검증 | [확인] freesound.org/help/faq |
| **ElevenLabs Sound Effects** | ElevenCreative Terms Exhibit 4 (2026-10-09 갱신) | **"plan permits commercial use"인 플랜에서만**, 그리고 게임 등에 **"combined with other material"** 형태로만 가능 | 무료 플랜 게시 시 "elevenlabs.io" 표기 필요, 무료 플랜은 상용 불가(헬프센터) | 단독 파일·샘플·SFX 라이브러리 형태로 배포 금지 → 게임 번들 내 원본 wav 노출 여부는 해석 여지 있음(법무 리스크) | [확인] elevenlabs.io/sound-effects-terms, 헬프센터 |
| **절차적 SFX** (sfxr/jsfxr 계열, 자체 신스) | 자체 생성물 | 가능 | — | 레트로 아케이드 톤에 잘 맞음. 킥·휘슬·UI음 | [설계안] |

---

## 3. 제안 자동화 파이프라인 [설계안]

```
[A] 베이스 메시 소스
    ├─ (주) bpy 절차적 휴머노이드 생성 (seed, 체형 파라미터)      ── 헤드리스 ✓
    └─ (보조) CC0 메시 (Quaternius/KayKit) 임포트 + 데시메이트     ── 헤드리스 ✓
                │
[B] 리그 ──────┤ 표준 스켈레톤(Quaternius 유니버설 or Mixamo 명명) 고정
                │ 절차적 메시는 생성 시 정점 그룹 직접 할당 / 외부 메시는 ARMATURE_AUTO
                │                                                  ── 헤드리스 ✓ (웨이트 검수는 사람 👁)
                │
[C] 애니메이션 세트
    ├─ CC0 범용 (Quaternius UAL1/2: idle/jog/sprint/strafe…)        ── 다운로드만 수동 1회
    ├─ 축구 전용: Mixamo(PoC) / Fab 유료팩(출시) / Blender 키프레임 ── Mixamo 다운로드는 수동 ✋
    └─ 절차적 보조: 상체 회전·시선·발 IK는 엔진 런타임에서 처리
                │
[D] 리타깃 ─────┤ Blender 스크립트(본 매핑 테이블 JSON) → 표준 스켈레톤으로 bake
                │ 루트모션 추출/제거, 15~20fps 리샘플(레트로 스테핑)   ── 헤드리스 ✓ / 품질 검수 👁
                │
[E] 검증 ───────┤ 자동 체크: tris 수 예산, 본 수 ≤ 30, 텍스처 ≤128px, 클립명 규칙,
                │ 라이선스 매니페스트(소스·라이선스·URL·접근일) 누락 시 실패  ── 헤드리스 ✓
                │ 자동 턴테이블/클립 썸네일 렌더(EEVEE/Workbench, -b)      ── 헤드리스 ✓ → 사람이 갤러리로 검수 👁
                │
[F] glTF 내보내기 ┤ GLB (메시+스켈레톤+NLA 클립), KHR_texture_transform 미사용, 샘플러 NEAREST 지정
                │                                                  ── 헤드리스 ✓
                │
[G] 엔진 임포트 ─┤ Godot: .glb 자동 임포트 + import 스크립트(EditorScenePostImport)
                │ Unity: glTFast 패키지 / Unreal: Interchange glTF        ── CLI 가능 [추정]
                │
[H] 팀 바리에이션 ┤ teams.json → 머티리얼 파라미터(색 3 + 패턴 + 등번호) 런타임 적용
                │                                                  ── 데이터 작업, 코드 자동 ✓
                │
[I] 인게임 확인 ─┘ 실제 해상도(예: 320×180~384×216 내부 렌더)에서 실루엣·가독성 확인 ── 사람 👁
```

헤드리스 실행 예시 형태(코드는 PART 1에서 작성): `blender -b -P tools/gen_player.py -- --seed 42 --out out/player_042.glb`

### 3.1 단계별 자동화 가능성

| 단계 | 헤드리스 스크립트 | 사람 필요 | 근거 |
|---|---|---|---|
| 메시 생성(절차적) | ✓ | 아트 디렉션 최초 1회 | [설계안] |
| 리그·웨이트 | ✓ | 어깨·고관절 변형 검수 | [추정] |
| Mixamo 다운로드 | ✗ (API 없음, 약관상 스크래핑도 비권장) | ✓ | [추정] |
| 리타깃·리샘플 | ✓ | 발 미끄러짐·손 관통 검수 | [추정] |
| glTF export / 엔진 import | ✓ | — | [추정] |
| 팀 색 바리에이션 | ✓ (데이터) | 색 대비·식별성 검수(색약 포함) | [설계안] |
| AI 3D 소품 | API 호출은 ✓ | 결과 선별·정리 ✓ | [추정] |
| 라이선스 매니페스트 | ✓ (검증) | 최초 등록 시 사람이 원문 확인 | [설계안] |

---

## 4. 최소 애니메이션 목록 [설계안]

### 4.1 PoC (1v1 ~ 5v5, 약 14클립)

| # | 클립 | 비고 |
|---|---|---|
| 1 | idle | 루프 |
| 2 | jog | 루프, 공 없음/드리블 공용 |
| 3 | sprint | 루프 |
| 4 | dribble_jog | 공 터치 타이밍 이벤트 |
| 5 | pass_short | 오른발 (왼발은 미러) |
| 6 | shoot | 킥 임팩트 프레임 이벤트 |
| 7 | header | 점프 헤딩 |
| 8 | slide_tackle | 루트모션 |
| 9 | standing_tackle | |
| 10 | fall / get_up | 2클립 |
| 11 | gk_idle | |
| 12 | gk_dive_left / right | 미러로 1클립 |
| 13 | gk_catch | |
| 14 | celebrate | 1종 |

### 4.2 11v11 출시판 (추가분, 누적 약 40~50클립)

- 이동: walk, jog_back, strafe_L/R, turn_180, decelerate/stop
- 볼 처리: trap_chest, trap_foot, lob_pass, long_kick, volley, bicycle_kick(선택), throw_in, corner_kick(= long_kick 재사용), penalty_runup
- 수비: shoulder_charge, block, jockey(수비 스텝)
- GK: gk_dive_high_L/R, gk_dive_low_L/R, gk_punch, gk_throw, gk_kick_out(goal kick / drop kick), gk_set
- 파울·상태: fall_forward/back, injured_loop, protest, card_react
- 연출: celebrate × 3~4종, dejected, kickoff_wait, walk_out(입장), handshake(선택)
- 심판: ref_run, ref_whistle, ref_card_show, ref_point
- 미러링으로 좌/우를 1클립으로 처리하면 실제 제작 수는 약 30~35개 [추정].

---

## 5. 레트로 룩 기법 (Sega ST-V / 1998 아케이드 톤) [설계안 + 추정]

| 기법 | 내용 | 엔진별 메모 [추정] |
|---|---|---|
| 저폴리 | 선수 300~800 tris, 피치 소품 최소. 플랫/고러드 셰이딩 | — |
| 저해상 텍스처 | 32~128px, 팔레트 축소(16~64색) | 빌드 스크립트에서 PNG 인덱스 팔레트 검증 |
| **Nearest 필터링** | 밉맵 없음 또는 최소 | Godot: `texture_filter = nearest`(프로젝트/머티리얼) / Unity: Filter Mode = Point / glTF sampler에 NEAREST 지정 |
| **저해상 내부 렌더 + 정수배 업스케일** | 내부 320×224(원작 해상도와 같은 비율 참고) 또는 모바일 와이드 384×216 / 426×240 → 정수배 nearest 업스케일, 남는 영역은 레터박스 | Godot: SubViewport + `viewport stretch` / Unity: 저해상 RenderTexture → 블릿 |
| 정점 지터 (선택) | 클립 공간 정점을 그리드로 스냅(PS1 스타일). ST-V는 PS1과 하드웨어가 다르므로 **과하게 쓰지 않음** | 정점 셰이더 1줄 수준 |
| 어파인 텍스처 왜곡 (선택) | 원근 보정을 끈 UV 보간 → 흔들림. 피치에는 쓰지 말 것(라인 왜곡) | `noperspective` 보간 |
| 애니메이션 스테핑 | 15~20fps로 샘플링, 보간 없음 | 리타깃 단계에서 bake |
| 디더링 / 색 깊이 축소 | 포스트 패스에서 15/16bit 양자화 + 오더드 디더 | 선택 |
| 그림자 | 블롭 섀도(원형 데칼)로 처리. 실시간 그림자 끔 → 모바일 성능에도 유리 | — |

모바일 측면: 내부 저해상 렌더는 필레이트를 크게 줄여 22명+관중 빌보드 상황에서도 저사양 기기 60fps에 유리하다 [추정].

---

## 6. 남은 수작업 목록 (Manual-work remaining)

1. **아트 디렉션 확정**: 체형 비율, 머리 크기, 색 팔레트, 레퍼런스 무드보드(원작 스크린샷은 내부 참고만 하고 에셋으로 쓰지 않음).
2. **라이선스 원문 확인 (법무)**: Mixamo 공식 FAQ/약관 원문(helpx 403로 미열람), CMU 원문 페이지(TLS 오류), Rokoko 무료 에셋 약관, Tripo·Rodin 플랜별 상용 조건, Unity EULA의 타 엔진 사용 가능 여부, ElevenLabs SFX 원본 파일 번들 노출 해석.
3. **Mixamo 클립 수동 다운로드**(PoC용 약 10개), 축구 클립 실제 존재 확인.
4. **축구 모션 키프레임 보정 또는 제작**: 슬라이딩·GK 다이브는 리타깃 후 발/손 접지를 수동 보정할 가능성이 높음.
5. **웨이트·변형 검수**: 어깨·골반(턴테이블 갤러리 기반).
6. **등번호·이름 비트맵 폰트 제작**(또는 OFL 폰트 래스터화 후 라이선스 기록).
7. **실루엣·색 가독성 검수**: 실제 모바일 화면 크기에서 팀 구분, 색약 시뮬레이션.
8. **관중 스프라이트·광고판 가상 브랜드 디자인**.
9. **사운드 큐레이션**: 관중 함성 루프, 휘슬, 킥음 선별(CC0 검증).
10. **엔진 확정 후 임포트 설정 1회 세팅**(필터, 압축, 애니 루프 플래그).

---

## 7. 리스크 요약

| 리스크 | 수준 | 대응 |
|---|---|---|
| Hunyuan3D 라이선스가 한국 영역 제외 | 높음 | 사용 금지 [확인] |
| Unity Asset Store 에셋의 비Unity 엔진 사용 | 중간 | 엔진 확정 전 구매 보류, 법무 확인 |
| Mixamo "technology preview" 지속성, 원본 재배포 금지 | 중간 | 저장소에는 bake된 결과만, 원본 FBX는 로컬/비공개 보관 + 대체 소스 확보 |
| Tripo·Rodin 무료 티어 상용 조건 불명확 | 중간 | 무료 티어 산출물 사용 금지 |
| Free 플랜 AI 출력(CC BY) 표기 의무 누락 | 낮음~중간 | 크레딧 화면 자동 생성(매니페스트 기반) |
| 실존 선수·구단·스폰서 닮은꼴 | 높음 | 가상 이름·가상 엠블럼, 실존 로고 금지, 리뷰 체크리스트 |
| TRELLIS 의존성(nvdiffrast 등) 라이선스 | 중간 | 사용 전 의존성 라이선스 확인 |
| 라이선스 불명 무료팩(Gumroad 축구 mocap 등) | 높음 | 사용 보류 |

---

## 8. 출처 (접근일 2026-12-15)

- Mixamo FAQ (Adobe Community 게시, 2022-09-29): https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400
- Mixamo 공식 FAQ (403으로 직접 열람 불가, 참조용): https://helpx.adobe.com/en/creative-cloud/faq/mixamo-faq.html
- Quaternius Universal Animation Library: https://quaternius.com/packs/universalanimationlibrary.html
- Quaternius Universal Animation Library 2: https://quaternius.com/packs/universalanimationlibrary2.html , https://quaternius.itch.io/universal-animation-library-2 , https://80.lv/articles/get-this-animation-asset-library-with-over-130-diverse-items
- KayKit Character Animations: https://kaylousberg.itch.io/kaykit-character-animations
- Kenney 라이선스: https://kenney.nl/support , Sports Pack(2D): https://kenney.nl/assets/sports-pack
- Fab EULA: https://www.fab.com/eula
- Fab "PS1-Style Soccer Team": https://www.fab.com/listings/3117a193-2fa2-488c-aedb-a31856773d55
- Unity Asset Store Terms/EULA: https://unity.com/legal/as-terms
- AA Soccer Mega Animations Pack: https://assetstore.unity.com/packages/3d/animations/aa-soccer-mega-animations-pack-241419
- AA Soccer Player Animations: https://marketplace.unity.com/packages/3d/animations/aa-soccer-player-animations-package-237656
- Studio33 Interactive Soccer 8: https://marketplace.unity.com/packages/3d/animations/studio33-interactive-soccer-8-210013
- CMU Mocap (원문, TLS 오류로 미열람): https://mocap.cs.cmu.edu/faqs.php / 미러 문구: https://paperswithcode.com/dataset/cmu-motion-capture / 변환본(CC BY-NC): https://data.4tu.nl/datasets/0448aab2-3332-449f-a8e2-d208cb58c7df
- Rokoko 무료 mocap: https://www.rokoko.com/mocap/free-mocap-assets , https://www.cgchannel.com/2020/03/get-150-free-mocap-moves-from-rokokos-motion-library
- 무료 축구 mocap 팩 기사: https://80.lv/articles/get-this-free-soccer-mocap-animation-pack-with-dribbles-juggling-more/
- Meshy 가격·라이선스: https://docs.meshy.ai/en/webapp/pricing
- Tripo (자사 블로그·도움말, 공식 가격 페이지 403): https://www.tripo3d.ai/blog/commercial-use-ai-3d-models , https://www.tripo3d.ai/product-doc/getting-started/pricing-credits
- Hyper3D Rodin 가격: https://hyper3d.ai/pricing , https://help.scenario.com/en/articles/rodin-hyper3d-models-the-essentials/
- Stable Fast 3D: https://huggingface.co/stabilityai/stable-fast-3d
- TRELLIS.2: https://github.com/microsoft/TRELLIS.2
- Hunyuan3D 2.1 License: https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1/blob/main/LICENSE
- AccuRig: https://www.cgchannel.com/2025/07/rig-and-animate-3d-characters-for-free-with-accurig-2-0/ , https://www.reallusion.com/Content/EULA/EULA.htm
- ElevenLabs Sound Effects Terms (2026-10-09 갱신): https://elevenlabs.io/sound-effects-terms
- ElevenLabs 무료 플랜 상용 불가·표기: https://help.elevenlabs.io/hc/en-us/articles/13313564601361
- Freesound FAQ: https://freesound.org/help/faq/
