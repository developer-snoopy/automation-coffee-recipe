# Release checklist

## GitHub repository

- 기본 브랜치 `main`에 초기 커밋을 푸시하고 `CI`가 통과하는지 확인합니다.
- `production`, `google-play`, `app-store-connect` Environment를 만들고
  운영 배포에는 필수 승인자를 설정합니다.
- `README.md`의 표에 있는 Variable과 Secret을 각 Environment에 등록합니다.
- `FIREBASE_CONFIG_JSON`은 `config/firebase.json` 전체 내용이며 데모 모드,
  자리표시자, 잘못된 앱 ID가 없는지 릴리스 검증기로 확인합니다.
- 수동 배포 워크플로는 기본 브랜치의 검증된 커밋에서만 실행합니다.

## Firebase

- Blaze 요금제와 Cloud Scheduler를 활성화합니다.
- Web, Android `com.developersnoopy.brewmate`, iOS
  `com.developersnoopy.brewmate` 앱을 등록합니다.
- Email/Password, Google, Apple 로그인 제공자를 활성화합니다.
- OAuth 승인 도메인과 Apple Service ID/Team ID/Key를 설정합니다.
- 배포 서비스 계정에 Hosting, Functions, Firestore, Storage와 Scheduler
  배포에 필요한 최소 권한을 부여합니다.
- `Deploy Firebase` 워크플로를 실행한 뒤 `/privacy`와 `/terms`를
  로그인하지 않은 브라우저에서 확인합니다.

## Google Play Console

- 패키지 `com.developersnoopy.brewmate` 앱을 만들고 Play App Signing을
  활성화합니다.
- Google Play Android Developer API 서비스 계정을 앱의 릴리스 권한에
  연결합니다.
- 스토어 설명, 아이콘, 1024x500 그래픽과 휴대전화 스크린샷을 등록합니다.
- 앱 액세스는 "제한 없음 - 심사자가 이메일 계정을 만들 수 있음"으로
  설명합니다.
- 광고 없음, 만 14세 이상 대상, 음식 및 음료 카테고리로 설정합니다.
- 데이터 보안 양식에 이메일, 표시 이름, 사용자 ID, 원두/Taste Map/브루
  콘텐츠를 계정 기능 및 개인화 목적으로 수집한다고 신고합니다. 광고나
  판매 목적의 공유는 없고 전송 중 암호화 및 계정 삭제를 지원합니다.
- `Deploy Android`를 먼저 `internal` 트랙으로 실행하고 기기 테스트 후
  상위 트랙으로 승격합니다.

## App Store Connect

- Bundle ID `com.developersnoopy.brewmate`를 만들고 Sign in with Apple
  capability를 활성화합니다.
- 앱 레코드, 배포 인증서, App Store 프로비저닝 프로파일과 App Store
  Connect API 키를 준비합니다.
- 6.9인치 또는 6.7인치 iPhone 및 필요한 iPad 스크린샷을 등록합니다.
- 개인정보 레이블에 연락처 정보(이메일), 사용자 콘텐츠, 사용자 ID를
  사용자 연결 데이터로 표시하고 앱 기능 및 개인화 목적으로 신고합니다.
- 연령 등급 설문에서 도박, 의료, 폭력, 성인 콘텐츠가 없음을 실제 기능과
  대조해 확인합니다.
- `Deploy iOS`를 실행하고 TestFlight 처리 완료 후 내부 테스터에서
  로그인, 알림, 브루와 계정 삭제를 검증합니다.

## Production gate

- 버전 이름과 Android/iOS 빌드 번호가 이전 배포보다 높은지 확인합니다.
- 실제 Firebase 설정으로 Web, Android, iOS의 이메일/Google/Apple 로그인을
  각각 확인합니다.
- 원두 저장부터 브루 피드백, 개인화 함수 처리까지 운영 환경에서 확인합니다.
- 개인정보 처리방침의 운영 도메인과 문의 채널을 스토어 등록 정보에
  동일하게 사용합니다.
- Android 심볼, iOS dSYM과 Dart 난독화 심볼 아티팩트를 해당 릴리스와 함께
  보관합니다.
