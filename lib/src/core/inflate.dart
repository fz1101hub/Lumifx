import 'dart:io';
import 'dart:typed_data';

/// Inflates [compressed] (zlib), giving up as soon as the output passes
/// [limit] bytes: a deflate stream can expand a thousandfold.
List<int> inflate(List<int> compressed, int limit) {
  final output = _LimitedSink(limit);
  ZLibDecoder().startChunkedConversion(output)
    ..add(compressed)
    ..close();
  return output.bytes.takeBytes();
}

class _LimitedSink implements Sink<List<int>> {
  _LimitedSink(this.limit);

  final int limit;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> chunk) {
    if (bytes.length + chunk.length > limit) {
      throw const FormatException('Shared data too large');
    }
    bytes.add(chunk);
  }

  @override
  void close() {}
}
