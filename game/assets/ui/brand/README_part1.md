# RETRO STRIKERS — PART 1 브랜드 및 타이틀

기존 PART 2~6의 네이비·골드 아케이드 디자인과 맞춘 브랜드 팩입니다.

## 파일 규격
- brand/retro_strikers_logo.png: 2048×1024 RGBA, 투명 여백, RETRO STRIKERS 워드마크.
- title/title_background.png: 2560×1440 RGB, 로고·버튼·텍스트가 없는 독립 배경. 왼쪽은 메뉴를 위한 어두운 여백.
- brand/app_icon.png: 1024×1024 RGB, 불투명 정사각형, 텍스트와 국기 없음.
- splash/splash.png: 1920×1080 RGB, 같은 로고를 사용한 완성형 정적 스플래시.
- splash/splash_background.png: 1920×1080 RGB, 로고 없는 배경. Godot에서 별도 로고를 애니메이션할 때 사용.
- buttons/: 768×192 RGBA 개별 버튼 22장. 9개 메뉴 문구(기본/눌림) 및 텍스트 없는 primary/secondary 4장.
- preview/: 실제 개별 에셋을 조합한 참고 이미지 2장. 게임 리소스로 직접 적용하지 말 것.

## Godot 적용
- 타이틀: Background TextureRect + 투명 Logo TextureRect + 독립적인 TextureButton. title_layout_preview.png와 ui_layout.json 참고.
- QUICK MATCH / TOURNAMENT / SETTINGS를 기본 화면에 사용. KICK OFF는 기존 UI 호환용. CONTINUE / NEW TOURNAMENT / BACK / PLAY AGAIN / MENU는 서브메뉴/결과 화면용.
- 이미 글자가 있는 버튼을 사용하는 경우 기존 Label은 숨겨 문구가 겹치지 않게 한다. 다른 언어나 동적 문구는 blank_normal/pressed를 사용한 뒤 기존 Label을 위에 배치.
- 레이아웃은 16:9를 기준으로 제안했으나 19.5:9 및 Safe Area를 실기기에서 점검. 고정 픽셀 좌표를 모바일에 그대로 사용하지 말 것.
- 스플래시는 정적 합성본 또는 독립 배경+로고 중 하나를 선택.
- 현재 게임 로직, 버튼 이벤트, 토너먼트 저장 동작은 수정하지 않는다. 에셋/레이아웃 교체만.
- 모든 파일은 별도 생성한 이미지 또는 프로그램으로 제작한 버튼. AI 생성 배경/아이콘/로고는 규격에 맞게 종횡비 유지 리사이즈 또는 여백 배치. 실제 Godot 및 iOS/Android 기기 검증은 아직 하지 않음.
