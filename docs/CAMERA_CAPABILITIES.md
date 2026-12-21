# ILCE-7CM2 기능 경계

상태는 명시한 경로에만 적용된다. 본체와 Sony 앱에서 가능한 기능이 독립 앱의 지원을 보장하지 않는다.

| 경로 | 기능 | 판정 |
| --- | --- | --- |
| [Imaging Edge Desktop](https://support.d-imaging.sony.co.jp/app/imagingedge/en/devices/index.php) | USB 및 Wi-Fi 원격 촬영 | CONFIRMED |
| [Camera Remote SDK](https://support.d-imaging.sony.co.jp/app/sdk/en/) | 공식 iOS 라이브러리 | UNSUPPORTED |
| [본체](https://helpguide.sony.net/ilc/2360/v1/ko/contents/0413_setting_memory.html) | 내부 1~3과 카드 M1~M4 등록 | CONFIRMED |
| [본체](https://helpguide.sony.net/ilc/2360/v1/ko/contents/0302_memory_recall.html) | 등록 설정 호출 | CONFIRMED |
| [설정 저장/불러오기](https://helpguide.sony.net/ilc/2360/v1/ko/contents/0601_save_load_settings.html) | 등록 설정 포함, 다이얼 1~3 위치에서 사용 불가 | CONFIRMED |
| 독립 iPhone 앱 | 명령별 읽기와 쓰기, 슬롯 조회·등록·호출·복사, 설정 파일 전송 | UNKNOWN |
| 본체와 앱 조합 | 연결 해제 후 활성 설정 유지, 수동 등록 후 전원 재시작 | NEEDS_DEVICE_TEST |

앱에서는 모드, 조리개, 셔터, ISO, 초점 모드와 영역, 화이트 밸런스, 드라이브, 손떨림 보정 9개를 모의 처리한다. Auto ISO 범위, 노출 보정, 측광, 피사체 인식, 룩, 파일 형식, 배터리, 렌즈 및 펌웨어 정보는 아직 제공하지 않는다.

모든 항목의 원격 명령명, 코드, 읽기, 쓰기, 값 범위, 실행 조건, 펌웨어, 인터페이스, 공식 근거 및 실기기 결과는 정식 자료 확보 후 각각 기록한다. 앱의 선택지는 실기기 지원표로 사용하지 않는다.
