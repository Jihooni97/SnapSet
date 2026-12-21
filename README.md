# SnapSet

Sony α7C II와 FE 16–35mm F2.8 GM II 사용자를 위한 iPhone 사진 프리셋 앱입니다. 이름과 번들 ID는 임시입니다. iOS 17 이상과 Xcode 27.3을 기준으로 만들었으며 SSH 연결에는 Apple SwiftNIO SSH와 SwiftNIO Transport Services를 사용합니다.

**현재 버전은 로컬 프리셋·시뮬레이션과 실험적인 무선 탐색 및 SSH 접근 인증을 지원합니다.** Sony 카메라의 탐색 광고, 실제 접근 인증 호환성, 기종 조회 및 촬영 제어는 장비 검증 전입니다.

## 실행과 확인

1. `SnapSet.xcodeproj`를 열고 SnapSet 스킴과 설치된 iPhone 시뮬레이터를 선택한 뒤 ⌘R을 누릅니다. ⌘U로 테스트를 실행합니다.
2. 실물 iPhone에서 실행하려면 Xcode의 Signing & Capabilities에서 본인의 Team과 고유한 Bundle Identifier를 선택합니다. iPhone에서 Developer Mode를 켜고 Xcode에서 기기를 선택합니다.
3. 프리셋을 열어 촬영값과 팁을 확인합니다. 기본 프리셋의 ‘편집 및 복제’는 원본을 유지합니다. + 버튼으로 새 프리셋을 만들 때는 이름과 설정 한 개 이상을 지정합니다.
4. ‘시뮬레이션으로 적용’을 누르면 모의 카메라가 켜집니다. 이후 홈의 ‘모의 적용’으로 바로 시험할 수 있습니다. 보관함에는 즐겨찾기와 최근 성공한 모의 적용 기록이 표시됩니다.
5. 카메라 탭의 실제 무선 카메라 검색을 열어 동일 네트워크의 Bonjour PTP·SSH 서비스를 찾습니다. SSH 기기나 직접 입력한 IP 및 포트에 대해 카메라에 표시된 SHA-256 지문과 접근 인증 정보를 입력하면 암호화 SSH 로그인을 시험할 수 있습니다.
6. 카메라 탭에서 두 번째 설정 실패를 켜고 두 항목 이상의 프리셋을 적용한 뒤 이전 모의 설정으로 복원해 봅니다. 시뮬레이션을 끄면 가상 카메라의 현재 값과 복원용 사본이 사라집니다.

프리셋과 즐겨찾기, 순서, 최근 사용한 프리셋 ID는 앱 내부 Application Support/presets-v1.json에 저장됩니다. 앱을 삭제하면 데이터도 지워집니다. 사진은 [AI로 제작한 예시](docs/ASSETS.md)입니다.

## 문서

- [목적](docs/PROJECT_OVERVIEW.md) · [요구사항](docs/REQUIREMENTS.md) · [결정 기록](docs/DECISIONS.md)
- [공식 자료 조사](docs/RESEARCH.md) · [지원 범위](docs/CAMERA_CAPABILITIES.md) · [통신](docs/PROTOCOL.md)
- [구조](docs/ARCHITECTURE.md) · [실기기 검증](docs/DEVICE_TEST_PLAN.md) · [개발 순서](docs/ROADMAP.md)
