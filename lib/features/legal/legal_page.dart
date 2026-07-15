import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scope.dart';

enum _LegalDocument { privacy, terms }

class LegalPage extends StatelessWidget {
  const LegalPage.privacy({super.key}) : _document = _LegalDocument.privacy;

  const LegalPage.terms({super.key}) : _document = _LegalDocument.terms;

  final _LegalDocument _document;

  @override
  Widget build(BuildContext context) {
    final privacy = _document == _LegalDocument.privacy;
    final sections = privacy ? _privacySections : _termsSections;
    return Scaffold(
      appBar: AppBar(
        title: Text(privacy ? '개인정보 처리방침' : '서비스 이용약관'),
        leading: IconButton(
          tooltip: '뒤로',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(
                AppScope.of(context, listen: false).isAuthenticated
                    ? '/settings'
                    : '/auth',
              );
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SelectionArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    privacy ? 'BrewMate 개인정보 처리방침' : 'BrewMate 서비스 이용약관',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '시행일: 2026년 7월 15일',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 28),
                  for (final section in sections) ...[
                    Text(
                      section.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(section.body),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalSection {
  const _LegalSection(this.title, this.body);

  final String title;
  final String body;
}

const _privacySections = [
  _LegalSection(
    '1. 처리 주체와 문의',
    'BrewMate(developer-snoopy)는 서비스 운영을 위해 아래 정보를 처리합니다. '
        '개인정보 관련 문의와 권리 행사는 '
        'https://github.com/developer-snoopy/automation-coffee-recipe/issues 에서 '
        '접수할 수 있습니다.',
  ),
  _LegalSection(
    '2. 수집하는 정보',
    '계정 식별자, 이메일 주소, 표시 이름과 로그인 제공자 정보를 수집합니다. '
        '서비스 사용 중 저장한 원두 특성, Taste Map, 추천 레시피, 브루 기록, '
        '만족도 및 상세 맛 피드백도 계정에 연결되어 저장됩니다. 알림 권한과 예약 '
        '상태는 기기에서 처리합니다.',
  ),
  _LegalSection(
    '3. 이용 목적',
    '수집한 정보는 인증, 기기 간 데이터 동기화, 레시피 추천, 개인화 모델 갱신, '
        '서비스 안정성 유지에 사용합니다. 완료된 상세 피드백은 사용자 식별 정보를 '
        '모델 파라미터에 포함하지 않는 공유 추천 모델 개선에 사용될 수 있습니다.',
  ),
  _LegalSection(
    '4. 처리 위탁과 국외 처리',
    '인증, 데이터베이스, 서버 함수와 웹 호스팅을 위해 Google Firebase 및 Google '
        'Cloud를 사용합니다. 선택한 로그인 방식에 따라 Google 또는 Apple이 인증 '
        '정보를 처리합니다. 데이터는 해당 제공자의 인프라가 위치한 국가에서 처리될 '
        '수 있으며, 각 제공자의 보안 및 개인정보 보호 조건이 적용됩니다.',
  ),
  _LegalSection(
    '5. 보유 기간과 삭제',
    '계정 정보와 서비스 데이터는 계정을 유지하는 동안 보관합니다. 설정의 '
        '"계정 및 데이터 삭제"를 실행하면 Firestore의 계정 문서와 하위 데이터 및 '
        'Firebase Authentication 계정이 삭제됩니다. 법적 의무가 있는 정보와 '
        '제공자의 제한된 백업 사본은 적용되는 의무 또는 백업 주기 동안 보관될 수 '
        '있습니다.',
  ),
  _LegalSection(
    '6. 이용자의 권리',
    '앱에서 저장된 원두와 Taste Map을 열람, 수정, 삭제할 수 있고 전체 계정과 '
        '데이터 삭제를 요청할 수 있습니다. 처리 제한이나 기타 개인정보 권리 행사가 '
        '필요하면 위 문의 채널로 요청할 수 있습니다.',
  ),
  _LegalSection(
    '7. 보안',
    '전송 구간 암호화, Firebase Authentication, 사용자별 Firestore 보안 규칙과 '
        '최소 권한의 서버 함수를 사용합니다. 다만 인터넷 기반 서비스의 위험을 완전히 '
        '제거할 수는 없습니다.',
  ),
  _LegalSection(
    '8. 아동의 개인정보',
    'BrewMate는 만 14세 미만 아동을 대상으로 하지 않습니다. 보호자 동의 없이 '
        '아동의 정보가 수집된 사실을 알게 되면 문의 채널로 알려주시기 바랍니다.',
  ),
  _LegalSection(
    '9. 방침 변경',
    '처리 방식이 바뀌면 이 페이지의 시행일과 내용을 갱신합니다. 중요한 변경은 '
        '서비스 내에서 별도로 안내할 수 있습니다.',
  ),
];

const _termsSections = [
  _LegalSection(
    '1. 서비스',
    'BrewMate는 원두 특성과 사용자의 맛 선호를 바탕으로 핸드드립 레시피를 '
        '추천하고 브루 기록과 피드백을 관리하는 서비스입니다.',
  ),
  _LegalSection(
    '2. 계정',
    '사용자는 정확한 계정 정보를 제공하고 로그인 수단을 안전하게 관리해야 합니다. '
        '계정을 통해 수행된 활동에 대한 책임은 관련 법령이 허용하는 범위에서 '
        '사용자에게 있습니다.',
  ),
  _LegalSection(
    '3. 추천 정보의 한계',
    '레시피는 통계 모델과 제한된 데이터에 기반한 참고 정보이며 동일한 결과를 '
        '보장하지 않습니다. 뜨거운 물과 추출 장비를 안전하게 취급하고, 화상이나 '
        '장비 손상을 방지하기 위한 제조사 지침을 따라야 합니다.',
  ),
  _LegalSection(
    '4. 허용되는 사용',
    '서비스를 불법적으로 사용하거나, 다른 사용자의 계정 또는 데이터에 접근하거나, '
        '서비스와 인프라의 안정성을 방해해서는 안 됩니다.',
  ),
  _LegalSection(
    '5. 사용자 데이터와 모델 개선',
    '사용자는 자신이 입력한 데이터에 대한 권리를 유지합니다. 서비스 제공과 '
        '개인화에 필요한 범위에서 해당 데이터를 처리하며, 상세 피드백은 개인정보 '
        '처리방침에 설명된 방식으로 공유 모델 개선에 사용될 수 있습니다.',
  ),
  _LegalSection(
    '6. 서비스 변경과 종료',
    '서비스 품질 또는 보안을 위해 기능을 변경하거나 중단할 수 있습니다. 사용자는 '
        '언제든지 설정에서 계정과 데이터를 삭제하여 이용을 종료할 수 있습니다.',
  ),
  _LegalSection(
    '7. 책임의 범위',
    '적용 법령이 허용하는 범위에서 BrewMate는 추천 결과의 취향 적합성이나 '
        '중단 없는 제공을 보증하지 않습니다. 고의 또는 중대한 과실 등 법률상 '
        '제한할 수 없는 책임은 제외되지 않습니다.',
  ),
  _LegalSection(
    '8. 문의와 약관 변경',
    '문의는 https://github.com/developer-snoopy/automation-coffee-recipe/issues '
        '에서 접수할 수 있습니다. 약관이 변경되면 이 페이지의 시행일과 내용을 '
        '갱신하며, 중요한 변경은 서비스 내에서 안내할 수 있습니다.',
  ),
];
