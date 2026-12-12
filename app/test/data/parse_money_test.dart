import 'package:fatura/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseMoney', () {
    test('aceita vírgula e ponto como decimal', () {
      expect(parseMoney('1234,56'), 1234.56);
      expect(parseMoney('1234.56'), 1234.56);
      expect(parseMoney('12.5'), 12.5);
    });

    test('aceita o formato que o app exibe', () {
      expect(parseMoney('R\$ 1.234,56'), 1234.56);
      expect(parseMoney(' 1.234 '), 1234);
      expect(parseMoney('1.234.567'), 1234567);
    });

    test('recusa vazio, zero, negativo e texto', () {
      expect(parseMoney(''), isNull);
      expect(parseMoney('0'), isNull);
      expect(parseMoney('-5'), isNull);
      expect(parseMoney('abc'), isNull);
    });
  });
}
