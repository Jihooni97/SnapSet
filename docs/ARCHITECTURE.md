# 앱 구조

- Presets.swift는 한국어로 표시하는 설정, 호환성 검사, 내장 프리셋을 정의한다.
- Library.swift는 Catalog를 복사해 변경한 뒤 파일에 원자적으로 기록한다. 성공한 변경만 UI에 반영하고 읽기 실패 시 원본을 보호한다.
- Simulation.swift의 Simulation은 메인 액터에서 중복 적용을 막고 MockTransport의 메모리 상태로 검증한다. 적용 전 스냅샷 하나를 유지한다.
- Home.swift, Detail.swift, CameraView.swift는 같은 Library와 Simulation을 사용한다.

실제 통신은 별도 CameraSession actor에서 처리할 계획이다. 연결 수명과 한 번에 하나의 적용 작업을 관리하고 await 이후에도 같은 세션인지 검사한다. 실제 쓰기에 앞서 장비별 지원표와 값 변환을 분리한다. 슬롯 명령이 확인될 때만 전용 서비스를 추가한다.
