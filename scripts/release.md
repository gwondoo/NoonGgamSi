**무료 · [MIT](https://github.com/gwondoo/NoonGgamSwi/blob/main/LICENSE) · macOS 13 이상 · Apple Silicon / Intel**

### v1.2.1 변경 사항

- 잠금과 잠자기가 겹쳐도 마지막 잠금이 풀릴 때 한 번만 작업을 재개합니다. 일시정지 중에는 기존 재개 시각을 유지합니다.
- 화면 구성이나 데스크톱이 바뀌면 진행 중인 휴식의 남은 시간에 맞춰 가림 창을 다시 표시합니다.
- 작업 중 타이머 갱신을 초당 4회에서 1회로 줄였습니다. 휴식 중에는 기존 응답 속도를 유지합니다.

**v1.1.0 이상**은 메뉴 막대의 **업데이트 확인…**을 이용하세요. **v1.0.0**은 아래 DMG를 직접 설치하세요.

### 설치 방법

1. 아래 **Assets**에서 **NoonGgamSwi.dmg**만 다운로드하세요. `.sha256`은 검증용이고 Source code는 소스 파일입니다.
2. 기존 눈깜쉬가 실행 중이면 메뉴 막대에서 종료하세요. DMG를 열고 **NoonGgamSwi**를 **Applications(응용 프로그램)** 폴더로 드래그하세요.
3. 디스크를 추출하고 응용 프로그램 폴더에서 눈깜쉬를 실행하세요. 화면 위쪽 메뉴 막대에 눈 아이콘과 타이머가 나타납니다.

### ‘Apple이 악성 코드가 없음을 확인할 수 없습니다’가 뜨면

무료 배포판에는 Apple Developer ID 서명과 공증이 없습니다. 이 저장소에서 직접 받은 파일이고 출처를 신뢰하는 경우에만 진행하세요.

1. 경고에서 **완료**를 누르세요.
2. **시스템 설정 → 개인정보 보호 및 보안 → 보안**으로 이동하세요.
3. NoonGgamSwi 옆 **그래도 열기**를 누르고 Mac 인증 후 **열기**를 선택하세요. 버튼이 없으면 응용 프로그램에서 앱을 다시 한 번 실행한 직후 확인하세요.

악성 코드가 감지됐거나 앱이 손상됐다는 경고가 나오면 실행하지 마세요. [Apple 공식 안내](https://support.apple.com/ko-kr/102445)

![눈깜쉬 첫 실행 안내 — 완료 → 시스템 설정 → 개인정보 보호 및 보안 → 눈깜쉬 옆 그래도 열기 → 인증 후 열기](https://raw.githubusercontent.com/gwondoo/NoonGgamSwi/main/assets/first-launch.png)

### Installation

Users of 1.0.0 should install manually once. From 1.1.0, use Check for Updates in the menu bar.

Download **NoonGgamSwi.dmg**, quit any running copy, drag the app into **Applications**, eject the disk and launch from Applications. Look for the eye in the menu bar.

This build has no Developer ID signature or Apple notarization. If macOS cannot verify the developer, use **System Settings → Privacy & Security → Open Anyway** only if you trust the download. Stop if macOS reports malware or damage. [Apple support](https://support.apple.com/en-us/102445)
