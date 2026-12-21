# M00 공개 자료 조사

2026-12-21 KST 기준 개발 환경은 Apple M5 Pro 48GB, macOS 27.3(26C62), Xcode 27.3(27C47), iOS SDK 27.3, Swift 6.4.4, Apple Clang 21.0.0, Git 2.54.0이다.

- [Camera Remote SDK](https://support.d-imaging.sony.co.jp/app/sdk/en/) 및 [Camera Remote Command](https://support.d-imaging.sony.co.jp/app/cameraremotecommand/en/index.html) 공개판 2.02.00은 2026-06-10 발표됐다. 두 제품의 목록에 ILCE-7CM2가 있다. SDK 지원 OS에 iOS는 없다. Command의 기종별 인터페이스는 패키지 README 확인이 필요하다. 일부 모델의 Camera Control PTP 2 사용 중단 예정 경고에도 유의한다.
- Command의 [영문](https://support.d-imaging.sony.co.jp/app/cameraremotecommand/en/index.html) 및 [일문](https://support.d-imaging.sony.co.jp/app/cameraremotecommand/ja/index.html) FAQ는 기업 고객에게만 제공한다고 명시한다. 국내 개인 평가 가능 여부는 Sony 한국 창구 dimkt@sony.co.kr에 문의할 사항이다. 문의를 발송하지 않았다.
- [Command 계약](https://support.d-imaging.sony.co.jp/app/cameraremotecommand/licenseagreement/en.html)과 [SDK 계약](https://support.d-imaging.sony.co.jp/app/sdk/licenseagreement/en.html)은 각각 배포 형식, 제한 자료의 공유, 최종 사용자 고지 및 동의 조건을 둔다. 상업 배포 전 적용 조건을 다시 검토한다.
- [본체 펌웨어](https://www.sony.co.kr/electronics/support/e-mount-body-ilce-7-series/ilce-7cm2/software/00301104)는 국내 공개 목록 기준 2.01(2025-11-11)이다. 사용자의 설치 버전은 미확인이다.
- [Creators' App](https://helpguide.sony.net/di-app/ca/v1/ko/contents/CA_save_camera_settings.html)은 지원 기기의 설정을 스마트폰에 최대 50개 저장할 수 있다. 제3자 명령 지원의 근거로 사용하지 않는다.
- [Apple Developer 계정](https://developer.apple.com/help/account/basics/about-your-developer-account/)에는 무료 개인 서명의 7일 제한이 있다. 배포 전에 [심사 가이드](https://developer.apple.com/app-store/review/guidelines/)에서 하드웨어 접근, 공개 API, 백그라운드 동작 및 개인정보 조건을 확인한다.
