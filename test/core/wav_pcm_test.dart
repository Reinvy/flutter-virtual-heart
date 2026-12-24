// Unit test — parser WAV → PCM (FR-06).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/core/utils/wav_pcm.dart';

/// Membuat byte RIFF header + chunk list.
Uint8List _wav(List<_Chunk> chunks) {
  final body = BytesBuilder();
  for (final chunk in chunks) {
    body.add(chunk.id.codeUnits);
    final size = ByteData(4)..setUint32(0, chunk.data.length, Endian.little);
    body.add(size.buffer.asUint8List());
    body.add(chunk.data);
    // Padding wajib bila ukuran chunk ganjil.
    if (chunk.data.length.isOdd) body.addByte(0);
  }

  final payload = body.takeBytes();
  final header = BytesBuilder()
    ..add('RIFF'.codeUnits)
    ..add(
      (ByteData(4)..setUint32(0, payload.length + 4, Endian.little))
          .buffer
          .asUint8List(),
    )
    ..add('WAVE'.codeUnits);
  return Uint8List.fromList([...header.takeBytes(), ...payload]);
}

/// Membuat chunk `fmt ` valid (default PCM 16-bit mono 16 kHz).
_Chunk _fmt({
  int audioFormat = 1,
  int channels = 1,
  int sampleRate = 16000,
  int bitsPerSample = 16,
}) {
  final bd = ByteData(16)
    ..setUint16(0, audioFormat, Endian.little)
    ..setUint16(2, channels, Endian.little)
    ..setUint32(4, sampleRate, Endian.little)
    ..setUint32(8, sampleRate * channels * (bitsPerSample ~/ 8), Endian.little)
    ..setUint16(12, channels * (bitsPerSample ~/ 8), Endian.little)
    ..setUint16(14, bitsPerSample, Endian.little);
  return _Chunk('fmt ', bd.buffer.asUint8List());
}

class _Chunk {
  const _Chunk(this.id, this.data);
  final String id;
  final List<int> data;
}

void main() {
  group('pcmFromWav', () {
    test('membaca chunk data meski ada LIST sebelum data', () {
      final wav = _wav([
        _fmt(),
        const _Chunk('LIST', [1, 2, 3, 4, 5, 6]),
        const _Chunk('data', [10, 20, 30, 40]),
      ]);

      expect(pcmFromWav(wav), [10, 20, 30, 40]);
    });

    test('melewati chunk berukuran ganjil beserta padding-nya', () {
      final wav = _wav([
        _fmt(),
        const _Chunk('JUNK', [9, 9, 9]),
        const _Chunk('data', [7, 8]),
      ]);

      expect(pcmFromWav(wav), [7, 8]);
    });

    test('menangani header WAV standar 44 byte PCM 16-bit mono', () {
      final wav = _wav([
        _fmt(),
        const _Chunk('data', [1, 2, 3, 4]),
      ]);

      expect(pcmFromWav(wav), [1, 2, 3, 4]);
    });

    test('melempar FormatException bila format non-PCM atau bukan 16-bit mono', () {
      final floatWav = _wav([
        _fmt(audioFormat: 3),
        const _Chunk('data', [1, 2, 3, 4]),
      ]);
      final stereoWav = _wav([
        _fmt(channels: 2),
        const _Chunk('data', [1, 2, 3, 4]),
      ]);
      final bit24Wav = _wav([
        _fmt(bitsPerSample: 24),
        const _Chunk('data', [1, 2, 3, 4]),
      ]);

      expect(() => pcmFromWav(floatWav), throwsFormatException);
      expect(() => pcmFromWav(stereoWav), throwsFormatException);
      expect(() => pcmFromWav(bit24Wav), throwsFormatException);
    });

    test('melempar FormatException bila data kosong atau panjang byte ganjil', () {
      final emptyData = _wav([_fmt(), const _Chunk('data', [])]);
      final oddData = _wav([_fmt(), const _Chunk('data', [1, 2, 3])]);

      expect(() => pcmFromWav(emptyData), throwsFormatException);
      expect(() => pcmFromWav(oddData), throwsFormatException);
    });

    test('melempar FormatException bila tidak ada chunk data', () {
      final wav = _wav([_fmt()]);

      expect(() => pcmFromWav(wav), throwsFormatException);
    });

    test('melempar FormatException bila bukan WAV atau terlalu pendek', () {
      final notWav = Uint8List.fromList(List.filled(64, 65));
      final tooShort = Uint8List.fromList([1, 2, 3]);

      expect(() => pcmFromWav(notWav), throwsFormatException);
      expect(() => pcmFromWav(tooShort), throwsFormatException);
    });
  });
}
