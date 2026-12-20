# 윈도우만으로 mcx 박힌 ipa 만들기 (PC에 아무것도 안 깔아도 됨)

GitHub의 맥 서버가 빌드+주입을 대신 한다. 넌 웹 클릭만.

## 1. GitHub 계정 + 저장소 만들기
1. github.com 가입(무료) → 로그인
2. 우상단 `+` → **New repository** → 이름 아무거나(예: `mcx-zhs`) → **Private** 선택 → Create

## 2. 소스 올리기 (드래그)
1. 새 repo 화면에서 **uploading an existing file** 링크 클릭
2. `C:\Users\dddaa\Desktop\OJBS-CLAUDE\mcx-zhs\` 폴더 **안의 내용 전부**를
   창에 드래그. (`src` 폴더, `build.sh`, `Makefile`, `README.md`,
   `.github` 폴더까지 전부. `.github`가 안 올라가면 폴더째 다시 드래그)
3. 아래 **Commit changes** 클릭

## 3. 빌드 돌리기
1. repo 상단 **Actions** 탭 → 왼쪽 **build-mcx-ipa** 클릭
2. 오른쪽 **Run workflow** 버튼
3. `ipa_url` 칸에 **깨끗한 원본 MediaFire 링크** 붙여넣기:
   `https://www.mediafire.com/file/5dgd6jwq0qmx5t3/Zombie_High_School_26.1217.00_zeus_v1.ipa/file`
4. **Run workflow** → 5~10분 기다리면 초록 체크

> MediaFire 자동 다운로드가 가끔 막힌다. 실패하면 repo에서 **Releases → 
> Create release → 원본 ipa를 asset으로 업로드**하고, 그 asset 링크(마우스 우클릭
> → 링크 복사)를 `ipa_url`에 넣어 다시 돌려라. 이건 확실하다.

## 4. 완성 ipa 받기
1. 끝난 빌드 클릭 → 맨 아래 **Artifacts** → `Zombie_High_School_mcx` 다운로드
2. 압축 풀면 `Zombie_High_School_mcx.ipa` 나온다 → **이게 mcx 박힌 ipa**

## 5. 지금 하던 대로 설치
1. 그 ipa를 MediaFire에 올리기
2. 아이패드에서 받아 **Esign으로 네 인증서로 서명 → 설치**
   (Zeus 서명본 아님 → Zeus 로그인창 안 뜸)
3. 게임 켜면 좌상단 mcx 패널. FPS 기본 ON, 안개 토글, 60↑ 안 튕김

---
빌드 실패하면 Actions 로그에서 **빨간 X 난 단계**를 열어서 그 텍스트 가져와.
바로 고쳐준다.
