# 통신 검증 전제

실행 코드에 실제 네트워크, 인증 및 카메라 명령은 없다.

[CIPA 백서](https://www.cipa.jp/std/documents/e/CIPA_DC-005_Whitepaper_ENG.pdf)에 따르면 표준 PTP-IP의 명령·데이터 연결과 이벤트 연결은 분리된다. 탐색과 인증은 별도 규약이 필요하다. [본체 PC 원격](https://helpguide.sony.net/ilc/2360/v1/ko/contents/0903_pc_remote_function.html)은 동일 AP 및 카메라 AP 접속을 안내한다. [접근 인증](https://helpguide.sony.net/ilc/2360/v1/ko/contents/221h_access_authentication_settings.html)을 유지한다. Command의 SSH 구성, 포트, 세션 생성·종료 순서, 이벤트 처리와 Bluetooth 필요 여부는 미확정이다.

공식 지원 확인 후 [Network.framework](https://developer.apple.com/documentation/network)로 연결을 검토한다. [TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy)에 따라 로컬 네트워크 목적을 선언하고 프로토콜에 필요한 경우에만 Bonjour 서비스나 멀티캐스트 권한을 추가한다. [TN3111](https://developer.apple.com/documentation/technotes/tn3111-ios-wifi-api-overview)에 따라 카메라 SSID 참가를 검토한다. 인증정보는 동의 후 Keychain에 보관한다.
