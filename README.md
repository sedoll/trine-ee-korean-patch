# Trine Enchanted Edition 한글패치 (Korean Patch)

**트라인 인챈티드 에디션 (Trine Enchanted Edition, Steam v2.12+ / `patch7.fbq` 포함 버전)** 용 비공식 한국어 패치입니다.

게임에 기본 내장된 한글 폰트(`NanumGothic`, `CompatibilityFont3`)를 활용하며, 별도의 실행 파일 변조나 기존 파일 덮어쓰기 없이 **`patch8.fbq` 파일 하나만 추가**하면 게임 내 언어 설정에서 **한국어**를 공식 언어처럼 선택할 수 있습니다.

## 주요 특징

- **전체 텍스트 100% 한국어 번역**
  - 메인 스토리 내레이션 및 대사 자막 (`locales.lua`, 396개 항목)
  - 전체 GUI, 메인 메뉴, 설정, 멀티플레이어, 팝업, 시스템 메시지 (73개 파일, 2,146개 항목)
  - 업적(Achievements) / 트로피, 비밀 수집품(시/편지), 아이템/스킬 업그레이드, 16개 스테이지 이름, 튜토리얼 툴팁 포함
- **원본 파일 무손상**
  - `patch8.fbq` 단일 아카이브로 제공되어 삭제만으로 언제든 원본 상태로 복구할 수 있습니다.
- **내장 한글 폰트 사용**
  - `patch7.fbq`에 포함된 `NanumGothic`(`useCompatibilityFont3 = true`)을 사용하여 깔끔한 한글 출력을 지원합니다.
- **영어 음성 + 한국어 UI/자막 지원**
  - UI와 자막만 한국어로 추가하고 음성 언어 목록은 기존 언어(영어 등)를 유지하도록 `locale_settings.lua`를 구성했습니다.
- **32비트 & 64비트 모두 지원**
  - 게임에 포함된 공식 컴파일러(`luac.exe`, `luac_x64.exe`)로 `.lub` 및 `.x64.lub` 바이트코드를 모두 빌드했습니다.

---

## 설치 방법

1. 이 저장소의 [Releases](../../releases) 페이지 또는 [`release/patch8.fbq`](release/patch8.fbq)에서 **`patch8.fbq`** 파일을 다운로드합니다.
2. Steam 라이브러리에서 **Trine Enchanted Edition** 우클릭 → **관리** → **로컬 파일 보기**를 클릭합니다.
3. 열린 폴더 안의 **`_enchanted_edition_`** 폴더에 `patch8.fbq` 파일을 복사합니다.
   - 기본 경로 예시:
     ```
     C:\Program Files (x86)\Steam\steamapps\common\Trine\_enchanted_edition_\patch8.fbq
     ```
4. 게임을 실행한 뒤, **Help & Options → Settings → Language Settings** (언어 설정) 메뉴에서:
   - **Subtitles and Menus (자막 및 메뉴)**: `Korean` (목록에서 `English` 바로 아래에 표시됩니다)
   - **Subtitles (자막)**: `On (켜기)`
   로 설정합니다. (음성 언어는 `English` 등 원하는 언어로 유지하세요.)

> **팁:** 게임 실행 전에 바로 한국어로 시작하고 싶다면 `%APPDATA%\Trine1\options.txt` 파일에서 아래 세 줄을 수정해도 됩니다.
> ```lua
> setOption(localeModule, "GuiLanguage", "ko")
> setOption(localeModule, "SubtitleLanguage", "ko")
> setOption(gameBaseApplicationModule, "ShowSubtitles", true)
> ```

---

## 패치 주의사항

> **비공식 팬 패치입니다. 사용에 따른 책임은 사용자에게 있습니다.**

1. **런처가 아닌 '게임 내' 언어 설정에서 선택해야 합니다**
   - 게임 실행 전 나타나는 런처(`trine1_launcher.exe`)의 `Language` 드롭다운 목록은 실행 파일에 고정되어 있어 `Korean`이 표시되지 않습니다.
   - 런처에서는 **`English` 그대로 두고 게임을 시작**한 뒤, 인게임 **Help & Options → Settings → Language Settings → Subtitles and Menus**에서 `English` 바로 아래의 **`Korean`**을 선택해 주세요.
2. **한글 설정 후 런처의 Language 드롭다운을 변경하지 마세요**
   - 이미 한글로 설정한 상태에서 이후 런처의 `Language` 드롭다운을 다른 언어로 변경하면 설정 파일(`%APPDATA%\Trine1\options.txt`)이 덮어씌워져 영어나 해당 언어로 되돌아갑니다.
3. **Trine Enchanted Edition (`_enchanted_edition_`) 전용입니다**
   - 구버전 오리지널 *Trine (2009)* 루트 폴더가 아닌 **`Trine\_enchanted_edition_`** 폴더에 `patch8.fbq`를 넣어야 정상 동작합니다.
   - 또한 내장 한글 폰트(`NanumGothic`)가 포함된 최신 Steam 버전(`patch7.fbq`가 존재하는 v2.12+ / v2.13)을 기준으로 제작되었습니다.
4. **음성 언어는 기존 언어(영어 등)를 유지하세요**
   - 본 패치는 한국어 UI와 자막을 제공하며 한국어 더빙은 포함하지 않습니다. `Audio Language`는 `English` 등 원하시는 음성 언어로 유지해 주세요.
5. **Steam 게임 업데이트 / 재설치 시**
   - 공식 업데이트로 `patch8.fbq` 이상의 파일이 추가되거나 게임을 완전히 삭제 후 재설치할 경우 패치 파일을 다시 적용하거나 최신 릴리스를 확인해 주세요.
6. **멀티플레이어 이용 시**
   - 본 패치는 로컬라이제이션 텍스트 및 로딩 화면 버튼 위치(`loading_window.lua`)만 포함하므로 싱글플레이는 물론 온라인 멀티플레이에도 지장이 없으나, 버전 불일치 경고가 뜰 경우 `patch8.fbq`를 잠시 제거해 확인해 주세요.

---

## 제거 방법

`_enchanted_edition_\patch8.fbq` 파일만 삭제하면 원래 상태로 완전히 복구됩니다.

---

## 직접 빌드하기 (기여자/수정용)

번역 문구를 수정하고 `patch8.fbq`를 다시 빌드하려면 Python 3.10+ 및 Steam판 Trine Enchanted Edition(`_enchanted_edition_\tools\` 포함)이 필요합니다.

```bash
# 기본 Steam 설치 경로 자동 탐색 후 release/patch8.fbq 빌드
python scripts/build_patch.py

# 게임 경로 직접 지정 및 게임 폴더에 바로 설치
python scripts/build_patch.py --game-dir "D:\SteamLibrary\steamapps\common\Trine\_enchanted_edition_" --install
```

### 저장소 구조

```text
trine-ee-korean-patch/
├── README.md
├── LICENSE
├── release/
│   └── patch8.fbq                         # 바로 적용 가능한 빌드 완료 패치 파일
├── scripts/
│   └── build_patch.py                     # .lua -> .lub/.x64.lub 컴파일 및 patch8.fbq 패키징
└── src/
    └── data/
        ├── script/
        │   ├── misc/locale_settings.lua   # 한국어(ko) 언어 및 CompatibilityFont3 등록
        │   └── gui/menu/loading_window.lua # 로딩 화면 건너뛰기 버튼과 자막 겹침 방지
        └── locale/
            ├── gui/ko/                    # GUI 한국어 번역 소스 (.lua, 73개 파일)
            └── subtitles/ko/
                └── locales.lua            # 스토리/대사 자막 한국어 번역 소스 (.lua)
```

---

## 참고 사항

- 이 패치는 **Trine Enchanted Edition**(`_enchanted_edition_`) 전용입니다. (구버전 오리지널 Trine 2009에는 적용되지 않습니다.)
- 오역, 어색한 표현, 줄바꿈/UI 넘침 제보 및 PR은 언제든 환영합니다!
- 본 프로젝트는 팬 제작 비공식 한글패치이며, *Trine* 및 관련 상표·자산의 권리는 Frozenbyte Oy에 있습니다.
