# 앱 구조

- Presets.swift는 한국어로 표시하는 설정, 호환성 검사, 내장 프리셋을 정의한다.
- Library.swift는 Catalog를 복사해 변경한 뒤 파일에 원자적으로 기록한다. 성공한 변경만 UI에 반영하고 읽기 실패 시 원본을 보호한다.
- Simulation.swift의 Simulation은 메인 액터에서 중복 적용을 막고 MockTransport의 메모리 상태로 검증한다. 적용 전 스냅샷 하나를 유지한다.
- CameraDiscovery.swift는 기종 입력 없이 탐색 결과를 반환하는 CameraDiscovering 인터페이스와 모의 탐색 제공자를 정의한다. CameraView의 검색 목록에서 모의 기기를 연결하면 Simulation에 탐색 결과가 남고 종료 때 초기화된다.
- WirelessDiscovery.swift는 NWBrowser에서 표준 PTP·SSH 서비스를 검색하고 직접 IP 주소 연결 후보를 구성한다. WirelessCameraView.swift는 실제 탐색 후보 및 접근 인증 상태를 표시한다.
- SSHAuthentication.swift는 입력한 SHA-256 지문을 검증하고 일치하면 제한 시간 내에 한 번의 표준 SSH 비밀번호 인증을 시도한다. 인증 결과 확인 후 연결을 종료한다.
- Home.swift, Detail.swift, CameraView.swift는 같은 Library와 Simulation을 사용한다.

실제 통신은 별도 CameraSession actor에서 처리할 계획이다. 연결 수명과 한 번에 하나의 적용 작업을 관리하고 await 이후에도 같은 세션인지 검사한다. 실제 쓰기에 앞서 장비별 지원표와 값 변환을 분리한다. 슬롯 명령이 확인될 때만 전용 서비스를 추가한다.
