// 공급유형별 청약 조건 요약(아주 간략한 일반 기준).
// 실제 자격·소득·자산 기준과 순위는 공고마다, 해마다 다르다. 화면에서 반드시 원문 공고 확인을 안내한다.
// 소득 기준의 '%'는 전년도 도시근로자 가구원수별 월평균소득 대비, 자산·자동차 기준은 해마다 고시되는 금액을 따른다.
import 'filters.dart';

class GuideItem {
  final String label, text;
  const GuideItem(this.label, this.text);
}

class TypeGuide {
  final String summary; // 한 줄 설명
  final List<GuideItem> items;
  final String? tip; // 알아 두면 좋은 점
  const TypeGuide(this.summary, this.items, {this.tip});
}

/// 계열 한 줄 설명
const familyIntro = {
  HousingFamily.publicRent: '저소득·무주택 가구를 위한 장기 공공임대. 임대료가 시세보다 많이 낮아요.',
  HousingFamily.happy: '청년·신혼부부·고령자 등을 위한 역세권·직주근접 공공임대.',
  HousingFamily.purchaseJeonse: '기존 주택을 사들이거나(매입) 전세로 저렴하게 빌려주는 임대.',
  HousingFamily.conversionPrivate: '일정 기간 임대 후 분양전환하거나, 민간이 공급하는 임대.',
  HousingFamily.publicSale: 'LH·지방공사 등이 공급하는 무주택자 대상 분양.',
  HousingFamily.privateSale: '민간 건설사가 공급하는 분양(가점제·추첨제).',
  HousingFamily.remainder: '청약 후 남거나 계약이 취소된 세대를 다시 공급하는 물량.',
};

const typeGuide = <String, TypeGuide>{
  'PERMANENT_RENT': TypeGuide('최저소득 계층을 위한 가장 저렴한 장기 임대', [
    GuideItem('대상', '생계·의료급여 수급자, 국가유공자, 한부모가족, 장애인, 북한이탈주민 등'),
    GuideItem('소득·자산', '일반 신청자는 소득 50~70% 이하 수준, 총자산·자동차 기준 충족'),
    GuideItem('주택', '무주택세대구성원'),
    GuideItem('임대 조건', '시세의 약 30% 수준, 2년마다 재계약(요건 유지 시 계속 거주)'),
  ]),
  'NATIONAL_RENT': TypeGuide('저소득 무주택 가구가 오래 살 수 있는 공공임대', [
    GuideItem('대상', '무주택세대구성원(면적에 따라 우선공급·청약통장 요건 다름)'),
    GuideItem('소득·자산', '소득 70% 이하(소형은 50% 이하 우선), 총자산·자동차 기준'),
    GuideItem('임대 조건', '시세의 60~80% 수준, 최장 30년 거주'),
  ]),
  'INTEGRATED_PUBLIC_RENT': TypeGuide('영구·국민·행복주택을 하나로 합친 새 공공임대', [
    GuideItem('대상', '무주택세대구성원'),
    GuideItem('소득·자산', '중위소득 150% 이하(1인·2인 가구 완화), 총자산·자동차 기준'),
    GuideItem('임대 조건', '소득에 따라 시세의 35~90%, 최장 30년 거주'),
  ]),
  'HAPPY': TypeGuide('청년·신혼부부·고령자를 위한 직주근접 공공임대', [
    GuideItem('청년', '만 19~39세 미혼 무주택자, 소득 100% 이하(1인 가구 완화)·자산 기준'),
    GuideItem('신혼부부', '혼인 7년 이내(예비 포함) 무주택, 소득 100%(맞벌이 120%) 이하'),
    GuideItem('그 밖에', '대학생, 만 65세 이상 고령자, 주거급여 수급자 등'),
    GuideItem('임대 조건', '시세의 60~80%, 청년 최대 6년·신혼 6~10년·고령자 20년 거주'),
  ]),
  'PURCHASE_RENT': TypeGuide('LH 등이 사들인 기존 주택을 저렴하게 임대', [
    GuideItem('일반', '생계·의료급여 수급자, 소득 50% 이하 등 저소득 무주택 가구'),
    GuideItem('청년', '만 19~39세 무주택 미혼, 소득 기준(가구·본인) 충족'),
    GuideItem('신혼·신생아·다자녀', '혼인 7년 이내·신생아 가구·미성년 자녀 2명 이상 등'),
    GuideItem('임대 조건', '유형별 시세의 30~80%, 거주 기간은 유형별로 다름'),
  ]),
  'LONG_JEONSE': TypeGuide('SH가 공급하는 서울 장기 전세(월세 없음)', [
    GuideItem('대상', '서울 거주 무주택세대구성원(청약통장 요건은 면적별로 다름)'),
    GuideItem('소득·자산', '전용 60㎡ 이하 소득 100%, 85㎡ 이하 120% 이하 수준, 자산·자동차 기준'),
    GuideItem('임대 조건', '주변 전세 시세의 80% 이하 보증금, 최장 20년 거주'),
  ]),
  'JEONSE_RENT': TypeGuide('입주자가 고른 주택을 공공이 전세 계약해 다시 빌려주는 임대', [
    GuideItem('대상', '수급자·저소득층, 청년, 신혼부부 등 유형별 무주택자'),
    GuideItem('임대 조건', '보증금 일부만 부담하고 지원금에 대한 낮은 이자를 냄'),
  ]),
  'PUBLIC_RENT': TypeGuide('5·10년 임대 후 분양으로 전환되는 공공임대', [
    GuideItem('대상', '무주택세대구성원, 청약통장(주택청약종합저축) 가입·납입 요건'),
    GuideItem('소득·자산', '소득 100% 이하 수준(특별공급 별도), 자산 기준'),
    GuideItem('임대 조건', '의무 임대기간 후 분양전환 우선권'),
  ]),
  'PUBLIC_SUPPORT_PRIVATE_RENT': TypeGuide('공공이 지원하고 민간이 운영하는 임대(옛 뉴스테이)', [
    GuideItem('일반공급', '만 19세 이상 무주택세대구성원(청약통장 불필요한 경우가 많음)'),
    GuideItem('특별공급', '청년·신혼부부·고령자 등, 소득 120% 이하 수준'),
    GuideItem('임대 조건', '시세의 95% 이하(특별공급은 더 낮음), 임대료 인상 연 5% 이내, 최장 8~10년'),
  ]),
  'PRIVATE_RENT': TypeGuide('민간 사업자가 공급하는 임대', [
    GuideItem('대상', '사업자가 공고에서 정함(무주택 여부·소득 요건 다양)'),
    GuideItem('임대 조건', '등록임대는 임대료 인상 연 5% 이내, 의무 임대기간 적용'),
  ]),
  'PUBLIC_SALE': TypeGuide('무주택자에게 공급하는 공공 분양', [
    GuideItem('주택·통장', '무주택세대구성원, 청약통장 1순위(수도권 가입 1년·지방 6개월 이상 등)'),
    GuideItem('일반공급', '저축 총액·납입 횟수 순, 전용 60㎡ 이하는 소득·자산 기준 적용'),
    GuideItem('특별공급', '신혼부부·생애최초·다자녀·노부모 부양·신생아 등(소득·자산 기준)'),
    GuideItem('유의', '전매 제한·실거주 의무가 붙을 수 있음'),
  ]),
  'NEWLYWED_HOPE': TypeGuide('신혼부부 전용 공공 분양', [
    GuideItem('대상', '혼인 7년 이내·예비 신혼부부, 만 6세 이하 자녀를 둔 한부모 가족'),
    GuideItem('주택·통장', '무주택세대구성원, 청약통장 가입 6개월 이상'),
    GuideItem('소득·자산', '소득 130%(맞벌이 140%) 안팎, 총자산 기준(해마다 고시)'),
  ]),
  'PRE_SALE': TypeGuide('본청약보다 앞서 당첨자를 정하는 사전청약', [
    GuideItem('대상', '본청약과 같은 유형별 자격(공공분양·신혼희망타운 등)'),
    GuideItem('유의', '본청약 때 자격을 다시 확인, 입주 시기가 늦어질 수 있음'),
  ]),
  'PRIVATE_SALE': TypeGuide('민간 아파트 분양(가점제·추첨제)', [
    GuideItem('1순위', '청약통장 가입 기간(수도권 1년, 규제지역 2년 등)·지역별 예치금 충족'),
    GuideItem('당첨 방식', '전용면적·지역에 따라 가점제(무주택 기간·부양가족·통장 기간)와 추첨제'),
    GuideItem('특별공급', '신혼부부·생애최초·다자녀·노부모 등(무주택·소득 기준)'),
    GuideItem('유의', '규제지역은 재당첨 제한·전매 제한이 있을 수 있음'),
  ]),
  'OFFICETEL': TypeGuide('오피스텔 분양(주택 청약과 별도)', [
    GuideItem('대상', '청약통장·무주택 요건 없이 만 19세 이상이면 대개 신청 가능'),
    GuideItem('방식', '청약홈 인터넷 청약 후 추첨'),
    GuideItem('유의', '주거용으로 쓰면 주택 수에 포함될 수 있음'),
  ]),
  'URBAN_HOUSING': TypeGuide('소형 도시형생활주택 분양', [
    GuideItem('대상', '청약통장 없이 신청 가능한 경우가 많음'),
    GuideItem('방식', '추첨 또는 선착순'),
    GuideItem('유의', '주택 수에 포함돼 다른 청약의 무주택 자격에 영향'),
  ]),
  'LODGING': TypeGuide('생활숙박시설(숙박시설)', [
    GuideItem('유의', '주택이 아니라 숙박시설이라 주거용 사용에 제한이 있음'),
  ]),
  'RANDOM': TypeGuide('미계약·잔여 세대를 추첨으로 다시 공급(일명 줍줍)', [
    GuideItem('대상', '청약통장·가점 불필요, 대개 해당 지역 거주 무주택 성인(공고별)'),
    GuideItem('방식', '청약홈 무순위 접수 후 추첨'),
    GuideItem('유의', '당첨되면 재당첨 제한 등 일반 당첨과 같은 규제가 붙을 수 있음'),
  ]),
  'ARBITRARY_SUPPLY': TypeGuide('무순위 후에도 남은 세대를 사업주체가 자율 공급', [
    GuideItem('대상', '거주지·주택 소유 제한이 완화되는 경우가 많음(공고별)'),
    GuideItem('방식', '추첨 또는 선착순'),
  ]),
  'RESUPPLY': TypeGuide('부적격·계약 취소로 생긴 세대를 다시 공급', [
    GuideItem('대상', '원래 공고의 자격 요건을 그대로 적용하는 경우가 많음'),
    GuideItem('방식', '청약홈 접수 후 추첨'),
  ]),
};
