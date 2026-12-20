import 'package:flutter_test/flutter_test.dart';
import 'package:moneytrack/core/security/pin_hasher.dart';

void main() {
  group('PinHasher', () {
    test('hash deterministik dengan salt sama', () {
      const salt = 'abc123';
      final h1 = PinHasher.hash('123456', salt);
      final h2 = PinHasher.hash('123456', salt);
      expect(h1, h2);
    });

    test('salt berbeda → hash berbeda', () {
      final h1 = PinHasher.hash('123456', 'saltA');
      final h2 = PinHasher.hash('123456', 'saltB');
      expect(h1, isNot(h2));
    });

    test('verify benar dengan PIN cocok', () {
      final salt = PinHasher.generateSalt();
      final hash = PinHasher.hash('123456', salt);
      expect(PinHasher.verify('123456', salt, hash), true);
    });

    test('verify salah dengan PIN beda', () {
      final salt = PinHasher.generateSalt();
      final hash = PinHasher.hash('123456', salt);
      expect(PinHasher.verify('654321', salt, hash), false);
    });

    test('timing attack resistance (constant-time)', () {
      final salt = PinHasher.generateSalt();
      final hash = PinHasher.hash('123456', salt);

      const iterations = 2000;

      // Ukur waktu untuk PIN yang salah di digit pertama vs digit terakhir
      final swFirst = Stopwatch()..start();
      for (var i = 0; i < iterations; i++) {
        PinHasher.verify('923456', salt, hash);
      }
      swFirst.stop();

      final swLast = Stopwatch()..start();
      for (var i = 0; i < iterations; i++) {
        PinHasher.verify('123459', salt, hash);
      }
      swLast.stop();

      // Pastikan keduanya tetap mengembalikan false
      expect(PinHasher.verify('923456', salt, hash), false);
      expect(PinHasher.verify('123459', salt, hash), false);

      // Pastikan hash beda panjang tetap ditolak dengan aman
      expect(PinHasher.verify('123456', salt, 'pendek'), false);

      // Selisih waktu eksekusi tidak boleh timpang drastis (tidak early-exit)
      final firstUs = swFirst.elapsedMicroseconds;
      final lastUs = swLast.elapsedMicroseconds;
      final ratio = firstUs > lastUs
          ? firstUs / (lastUs + 1)
          : lastUs / (firstUs + 1);
      expect(ratio, lessThan(3.0));
    });
  });
}