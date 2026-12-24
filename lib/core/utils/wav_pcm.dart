// Parser WAV → PCM mentah.
//
// Rekaman `record` menghasilkan file WAV; engine STT on-device hanya menerima
// PCM 16-bit little-endian mono tanpa header. Header WAV tidak selalu 44 byte
// (chunk `LIST`/`JUNK` bisa muncul sebelum `data`), jadi chunk dibaca berurutan
// sambil memvalidasi chunk `fmt ` bila tersedia.
import 'dart:math' as math;
import 'dart:typed_data';

/// Mengembalikan payload chunk `data` dari [wav].
///
/// Melempar [FormatException] bila:
/// - file bukan WAV (`RIFF`/`WAVE`),
/// - chunk `fmt ` bukan PCM 16-bit mono,
/// - tidak ada chunk `data`, atau payload `data` kosong / berukuran ganjil
///   (tidak valid untuk sampel PCM 16-bit).
Uint8List pcmFromWav(Uint8List wav) {
  if (wav.length < 12) {
    throw const FormatException('WAV data is too short');
  }
  if (_fourCC(wav, 0) != 'RIFF' || _fourCC(wav, 8) != 'WAVE') {
    throw const FormatException('Invalid WAV header');
  }

  var offset = 12;
  final view = ByteData.sublistView(wav);

  while (offset + 8 <= wav.length) {
    final id = _fourCC(wav, offset);
    final size = view.getUint32(offset + 4, Endian.little);
    final dataStart = offset + 8;

    if (id == 'fmt ') {
      if (size < 16 || dataStart + 16 > wav.length) {
        throw const FormatException('Invalid WAV fmt chunk');
      }
      final audioFormat = view.getUint16(dataStart, Endian.little);
      final channels = view.getUint16(dataStart + 2, Endian.little);
      final bitsPerSample = view.getUint16(dataStart + 14, Endian.little);
      if (audioFormat != 1 || channels != 1 || bitsPerSample != 16) {
        throw FormatException(
          'Unsupported WAV format: pcm=$audioFormat ch=$channels bits=$bitsPerSample',
        );
      }
    } else if (id == 'data') {
      final end = math.min(dataStart + size, wav.length);
      final length = end - dataStart;
      if (length <= 0) {
        throw const FormatException('WAV data chunk is empty');
      }
      if (length.isOdd) {
        throw const FormatException('WAV 16-bit PCM data has odd byte length');
      }
      return Uint8List.sublistView(wav, dataStart, end);
    }

    // Chunk berukuran ganjil diikuti satu byte padding.
    offset = dataStart + size + (size.isOdd ? 1 : 0);
  }

  throw const FormatException('WAV data chunk not found');
}

String _fourCC(Uint8List bytes, int offset) =>
    String.fromCharCodes(bytes, offset, offset + 4);
