# 눈깜시 · NoonGgamSi

눈깜시는 ‘눈 감는 시간’을 줄인 이름이에요.

**20분마다, 20초만.** Mac 메뉴 막대에서 작동하는 무료 눈 휴식 타이머입니다. 휴식 시간이 되면 연결된 화면을 어둡게 하고, 시간이 끝나면 자동으로 작업 화면으로 돌아갑니다.

[DMG 다운로드](https://github.com/gwondoo/NoonGgamSi/releases/latest/download/NoonGgamSi.dmg) · [최신 릴리스와 설치 방법](https://github.com/gwondoo/NoonGgamSi/releases) · [문제 제보](https://github.com/gwondoo/NoonGgamSi/issues/new/choose)

![휴식이 끝나기 직전 눈이 열리는 모습과 건너뛰기·미루기 단축키](assets/break.png)

## 시작하기

1. macOS 13 이상에서 **NoonGgamSi.dmg**를 열고 눈깜시를 응용 프로그램으로 옮깁니다. 기존 사용자는 [업데이트 방법](#업데이트)을 확인하세요.
2. 응용 프로그램에서 실행한 뒤 메뉴 막대의 눈 아이콘을 누릅니다. **지금 휴식하기**로 바로 체험할 수 있습니다.
3. Developer ID 서명과 Apple 공증이 없는 무료 배포판입니다. 실행이 차단되면 [설치 안내](scripts/release.md)를 확인하세요.

![눈깜시 첫 실행 안내 — 완료 → 시스템 설정 → 개인정보 보호 및 보안 → 눈깜시 옆 그래도 열기 → 인증 후 열기](assets/first-launch-si.png)

## 휴식 조절하기

Finder와 업데이트 창의 앱 아이콘은 눈을 뜬 모습입니다. 메뉴 막대에서는 작업 시간이 줄어들수록 눈이 서서히 감깁니다. **휴식 마지막 3초**에는 휴식 화면과 메뉴 막대의 눈이 함께 열립니다. macOS에서 동작 줄이기를 켜면 휴식이 끝날 때까지 눈을 감고 있습니다.

일시정지하면 눈을 감은 캐릭터 위에 노란색 일시정지 표시가 나타납니다. **메뉴 막대에 아이콘만 표시**를 켜면 초마다 숫자를 다시 그리지 않아 자원 사용량이 줄어듭니다. 메뉴를 열면 남은 시간을 확인할 수 있습니다.

메뉴 막대 아이콘 크기는 16·18·22pt 중에서 선택할 수 있습니다.

| 하고 싶은 일 | 방법 |
|---|---|
| 휴식 중 5분 미루기 | ⌥ Option + Esc |
| 이번 휴식 건너뛰기 | Esc를 2초간 누르기. 설정에서 5초로 변경 가능 |
| 회의 중 화면 가림 방지 | 메뉴에서 1시간 일시정지. 언제든 재개 가능 |
| 눈을 감고 종료 시점 알기 | 휴식 종료 효과음 켜기 |
| 화면을 오래 읽을 때 | 자리 비움 기준을 늘리거나 감지 끄기 |

휴식 중에는 **5분 미루기** 버튼도 사용할 수 있습니다. 다른 앱이나 macOS가 Option + Esc를 사용하는 경우에 유용합니다.

기본값은 키보드와 마우스 입력이 5분 이상 없으면 자리 비움으로 처리하고 다음 입력부터 새 주기를 시작합니다. 완료한 휴식의 횟수와 시간만 오늘의 통계에 포함합니다. 설정 초기화는 통계와 로그인 항목을 유지합니다.

## 개인정보와 호환성

설정과 통계는 Mac에 보관합니다. 자리 비움 감지는 마지막 입력 이후 경과 시간을 사용합니다. 타이머는 오프라인에서 작동합니다. 자동 확인이 켜져 있으면 Sparkle이 실행 시와 이후 24시간마다 GitHub에 업데이트 목록을 요청합니다. 앱 설치는 사용자가 선택합니다.

Apple Silicon과 Intel 실행 파일을 함께 제공합니다. 실기 테스트는 Apple Silicon에서 진행했습니다. 휴식 화면은 잠금 화면이 아니며, 다른 앱이 키보드 포커스를 가져가면 가림이 해제될 수 있습니다.

## 업데이트

v1.3.0부터 눈깜쉬가 **눈깜시**로 바뀌었습니다. 기존 사용자는 앱 안에서 업데이트하세요. Finder에 이전 파일명이 남아도 앱을 추가로 설치할 필요는 없습니다.

**v1.0.0 사용자는 [최신 DMG](https://github.com/gwondoo/NoonGgamSi/releases/latest/download/NoonGgamSi.dmg)를 한 번 직접 설치해 주세요.** 기존 앱을 종료하고 기존 앱을 다른 폴더로 옮긴 뒤 새 앱을 설치하면 설정과 통계가 유지됩니다.

v1.1.0부터 메뉴 막대에서 **업데이트 확인…**을 누르면 새 정식 버전을 앱 안에서 설치하고 재실행할 수 있습니다. **자동 업데이트 확인**을 꺼도 수동 확인은 가능합니다. 자동 알림은 휴식이 끝날 때까지 미룹니다. Sparkle의 업데이트 서명은 Apple의 공증과 별개입니다.

## English

A free macOS menu bar timer. Take a 20-second screen break every 20 minutes. Drag the app into Applications, launch it, then click the eye icon. The eyes gently open in the final three seconds unless Reduce Motion is on. Hold Esc to skip or press Option + Esc to snooze for five minutes. [Installation and first launch](scripts/release.md).

From 1.1.0, Sparkle checks stable releases on launch and daily. Turn off automatic checks in the menu bar or check manually. Installation requires confirmation. Users on 1.0.0 need to replace the app manually once.

## Build

On macOS with Swift, Xcode Command Line Tools and Python 3.11+ or uv, run `bash scripts/build.sh`. The script runs the clock tests and creates `.build/NoonGgamSi.dmg`. The optional `bash scripts/smoke.sh` test briefly covers all connected displays.

## License

[MIT](LICENSE) · Copyright © 2026 gwondoo

Includes [Sparkle](https://github.com/sparkle-project/Sparkle) under its own license, included in the application resources.
