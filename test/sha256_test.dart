import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomodoro/utils/sha256.dart';

void main() {
  group('SHA-256', () {
    test('标准测试向量', () {
      expect(
        sha256Hex(utf8.encode('')),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        sha256Hex(utf8.encode('abc')),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        sha256Hex(
          utf8.encode(
            'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
          ),
        ),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });

    test('分块写入百万字节结果正确', () {
      final hasher = Sha256();
      final chunk = utf8.encode('a' * 1000);
      for (var i = 0; i < 1000; i++) {
        hasher.add(chunk);
      }
      expect(
        hasher.hexDigest(),
        'cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0',
      );
    });
  });
}
