# 무선 연결 및 통신 검증

실제 네트워크 탐색과 표준 SSH 접근 인증을 구현했다. 카메라 제어 명령, SSH 터널/채널 구성, PTP 세션 및 기종 조회는 아직 구현되지 않았다.

## 자동 탐색

- Apple [Network.framework](https://developer.apple.com/documentation/network)의 NWBrowser로 표준 `_ptp._tcp` 및 `_ssh._tcp` Bonjour 서비스를 10초 동안 찾는다. PTP는 [IANA 등록 서비스](https://www.iana.org/assignments/service-names-port-numbers?page=124)이며 SSH는 인증 후보 검색용이다. 기종 입력 없이 동작한다. Sony 카메라가 이 서비스 유형을 광고하는지는 미확인이다. SSH 서비스가 발견되면 광고 포트를 사용하고, PTP 서비스로 SSH 연결을 시도하지 않는다.
- [Sony 공식 Remote Camera Tool](https://www.sony.com/electronics/support/articles/DIRCT06012)에 있는 직접 IP 연결 흐름도 제공한다. 직접 연결 기본 포트 22는 표준 SSH 포트이며 Sony 장비의 실제 포트 및 서비스 광고 방식은 확인이 필요하다.
- [TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy)에 따라 로컬 네트워크 목적과 두 Bonjour 서비스 유형을 선언한다. [본체 PC 원격](https://helpguide.sony.net/ilc/2360/v1/ko/contents/0903_pc_remote_function.html)은 동일 AP 및 카메라 AP 접속을 안내한다. iPhone의 Wi-Fi 설정에서 동일 네트워크에 접속한다.

## SSH 접근 인증

- [본체 접근 인증](https://helpguide.sony.net/ilc/2360/v1/ko/contents/221h_access_authentication_settings.html)은 SSH 암호화 및 사용자 인증을 명시한다. 카메라 [접근 인증 정보](https://helpguide.sony.net/ilc/2360/v1/en/contents/221h_access_authentication_information.html)의 사용자가 직접 입력한 SHA-256 지문을 서버 공개키와 대조하고, 일치할 때만 비밀번호 인증을 요청한다. 지문 형식은 SHA-256 Base64 및 32바이트 16진수를 지원한다. Sony 기종의 실제 표시 형식과 SSH 키 알고리즘 호환성은 확인이 필요하다.
- Apple [SwiftNIO SSH](https://github.com/apple/swift-nio-ssh)와 [SwiftNIO Transport Services](https://github.com/apple/swift-nio-transport-services)로 표준 SSH 핸드셰이크를 구현했다. TCP 연결은 8초, 인증은 12초 후 종료한다. 한 번의 로그인 확인만 하고 SSH 연결을 닫는다. 비밀번호, 지문, 실제 기기 정보는 저장하거나 로그로 출력하지 않는다.
- [CIPA 백서](https://www.cipa.jp/std/documents/e/CIPA_DC-005_Whitepaper_ENG.pdf)에 따르면 표준 PTP-IP의 명령·데이터 연결과 이벤트 연결은 분리된다. Sony의 탐색 규약, SSH 내부 전송 방식, 포트, 세션 생성·종료 순서와 이벤트 처리는 정식 Command 명세 및 장비에서 확인해야 한다.
