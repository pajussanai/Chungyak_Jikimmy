// 배포 전 데이터 검사(GitHub Actions에서도 실행): 내부 필드 없음, web/data/v1의 모든 참조 파일 존재·SHA-256 일치,
// 상세 경로·해시 일관성, 참조되지 않는 파일 없음, status.json(있으면) 형식·dataVersion 확인.
//
//   cd app && dart run tool/verify_data.dart [폴더]
import 'dart:io';

import 'src/data_files.dart';

void main(List<String> args) {
  final dir = Directory(args.isNotEmpty ? args.first : 'web/data/v1');
  final files = readTree(dir);
  final r = checkData(files, requireNoExtra: true, publicOnly: true);
  stdout.writeln(
    '${dir.path}: 파일 ${files.length}개, 월 ${r.months}개, 일정 ${r.events}건, 상세 ${r.details}건, 목록·이력 공고 ${r.listed}건, status.json ${files.containsKey('status.json') ? '있음' : '없음'}',
  );
  if (!r.ok) {
    stderr.writeln(
      '데이터 검사 실패 ${r.errors.length}건:\n  ${r.errors.take(30).join('\n  ')}',
    );
    exit(1);
  }
  stdout.writeln('데이터 검사 통과');
}
