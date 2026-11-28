// Audio stream DTOs (ported from ytm-rs/src/innertube.rs & backend.rs).

enum AudioSourceType {
  localFile,
  visionOsProgressive,
  visionOsHls,
}

class ResolvedAudioDto {
  final AudioSourceType sourceType;
  final String urlOrPath;
  final Map<String, String> headers;
  final int sizeBytes;
  final int durationMs;
  final double? loudnessDb;
  final bool isOpus;
  final int? itag;

  const ResolvedAudioDto({
    required this.sourceType,
    required this.urlOrPath,
    this.headers = const {},
    this.sizeBytes = 0,
    this.durationMs = 0,
    this.loudnessDb,
    this.isOpus = false,
    this.itag,
  });

  bool get isLocal => sourceType == AudioSourceType.localFile;
  bool get isHls => sourceType == AudioSourceType.visionOsHls;
}

class StreamRefusedException implements Exception {
  final String status;
  final String reason;

  const StreamRefusedException(this.status, this.reason);

  @override
  String toString() => '$status: $reason';
}
