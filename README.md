# SnapSet

Sony α7C II와 FE 16–35mm F2.8 GM II 사용자를 위한 iPhone 사진 프리셋 앱입니다. 이름과 번들 ID는 임시입니다. iOS 17 이상과 Xcode 27.3을 기준으로 만들었으며 외부 패키지를 사용하지 않습니다.

**현재 버전은 로컬 프리셋과 시뮬레이션 전용입니다.** 카메라를 탐색하거나 설정을 전송하지 않습니다. M01의 실물 연결은 아직 검증되지 않았습니다.

## 실행과 확인

1. `SnapSet.xcodeproj`를 열고 SnapSet 스킴과 설치된 iPhone 시뮬레이터를 선택한 뒤 ⌘R을 누릅니다. ⌘U로 테스트를 실행합니다.
2. 실물 iPhone에서 실행하려면 Xcode의 Signing & Capabilities에서 본인의 Team과 고유한 Bundle Identifier를 선택합니다. iPhone에서 Developer Mode를 켜고 Xcode에서 기기를 선택합니다.
3. 프리셋을 열어 촬영값과 팁을 확인합니다. 기본 프리셋의 ‘편집 및 복제’는 원본을 유지합니다. + 버튼으로 새 프리셋을 만들 때는 이름과 설정 한 개 이상을 지정합니다.
4. ‘시뮬레이션으로 적용’을 누르면 모의 카메라가 켜집니다. 이후 홈의 ‘모의 적용’으로 바로 시험할 수 있습니다. 보관함에는 즐겨찾기와 최근 성공한 모의 적용 기록이 표시됩니다.
5. 카메라 탭에서 두 번째 설정 실패를 켜고 두 항목 이상의 프리셋을 적용한 뒤 이전 모의 설정으로 복원해 봅니다. 시뮬레이션을 끄면 가상 카메라의 현재 값과 복원용 사본이 사라집니다.

프리셋과 즐겨찾기, 순서, 최근 사용한 프리셋 ID는 앱 내부 Application Support/presets-v1.json에 저장됩니다. 앱을 삭제하면 데이터도 지워집니다. 사진은 [AI로 제작한 예시](docs/ASSETS.md)입니다.

## 문서

- [목적](docs/PROJECT_OVERVIEW.md) · [요구사항](docs/REQUIREMENTS.md) · [결정 기록](docs/DECISIONS.md)
- [공식 자료 조사](docs/RESEARCH.md) · [지원 범위](docs/CAMERA_CAPABILITIES.md) · [통신](docs/PROTOCOL.md)
- [구조](docs/ARCHITECTURE.md) · [실기기 검증](docs/DEVICE_TEST_PLAN.md) · [개발 순서](docs/ROADMAP.md)
