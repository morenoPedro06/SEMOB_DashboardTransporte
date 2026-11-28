import 'package:semob_etl_api/src/infraestrutura/codigos_pendentes_em_memoria.dart';
import 'package:test/test.dart';

void main() {
  final agora = DateTime.utc(2026, 11, 27, 12);
  final expiraEm = agora.add(const Duration(minutes: 10));
  late CodigosPendentesEmMemoria repo;

  setUp(() => repo = CodigosPendentesEmMemoria());

  test('consome uma única vez', () {
    repo.guardar('a@x.com', 'AAAA1111', expiraEm: expiraEm);
    expect(repo.consumirSeValido('a@x.com', 'AAAA1111', agora: agora), isTrue);
    expect(repo.consumirSeValido('a@x.com', 'AAAA1111', agora: agora), isFalse);
  });

  test('recusa código errado sem consumir o certo', () {
    repo.guardar('a@x.com', 'AAAA1111', expiraEm: expiraEm);
    expect(repo.consumirSeValido('a@x.com', 'ZZZZ9999', agora: agora), isFalse);
    expect(repo.consumirSeValido('a@x.com', 'AAAA1111', agora: agora), isTrue);
  });

  test('um código novo substitui o anterior', () {
    repo
      ..guardar('a@x.com', 'AAAA1111', expiraEm: expiraEm)
      ..guardar('a@x.com', 'BBBB2222', expiraEm: expiraEm);
    expect(repo.consumirSeValido('a@x.com', 'AAAA1111', agora: agora), isFalse);
    expect(repo.consumirSeValido('a@x.com', 'BBBB2222', agora: agora), isTrue);
  });

  test('recusa depois de expirar', () {
    repo.guardar('a@x.com', 'AAAA1111', expiraEm: expiraEm);
    expect(repo.consumirSeValido('a@x.com', 'AAAA1111', agora: expiraEm), isFalse);
  });

  test('descartar com código só remove se for o mesmo código', () {
    repo
      ..guardar('a@x.com', 'BBBB2222', expiraEm: expiraEm)
      ..descartar('a@x.com', codigo: 'AAAA1111');
    expect(repo.consumirSeValido('a@x.com', 'BBBB2222', agora: agora), isTrue);
  });
}
