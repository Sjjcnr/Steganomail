import 'package:flutter/services.dart';

class PickedMedia {
  final String path;
  final String name;
  final int sizeBytes;
  final String mediaType; // "image" | "audio"
  final int? width;
  final int? height;
  final int? channels;
  final int? sampleRate;
  final int? bitsPerSample;
  final double? durationSeconds;
  final int totalSlots;
  final int capacitySymBytes;
  final int capacityAsymBytes;

  const PickedMedia({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.mediaType,
    this.width,
    this.height,
    this.channels,
    this.sampleRate,
    this.bitsPerSample,
    this.durationSeconds,
    required this.totalSlots,
    required this.capacitySymBytes,
    required this.capacityAsymBytes,
  });

  factory PickedMedia.fromMap(Map<Object?, Object?> map) {
    return PickedMedia(
      path: map['path'] as String,
      name: map['name'] as String,
      sizeBytes: (map['sizeBytes'] as num).toInt(),
      mediaType: map['mediaType'] as String,
      width: (map['width'] as num?)?.toInt(),
      height: (map['height'] as num?)?.toInt(),
      channels: (map['channels'] as num?)?.toInt(),
      sampleRate: (map['sampleRate'] as num?)?.toInt(),
      bitsPerSample: (map['bitsPerSample'] as num?)?.toInt(),
      durationSeconds: (map['durationSeconds'] as num?)?.toDouble(),
      totalSlots: (map['totalSlots'] as num).toInt(),
      capacitySymBytes: (map['capacitySymBytes'] as num).toInt(),
      capacityAsymBytes: (map['capacityAsymBytes'] as num).toInt(),
    );
  }

  String get metaSummary {
    if (mediaType == 'image') {
      return '${width ?? 0}×${height ?? 0} px RGBA · ${_fmtBytes(sizeBytes)}';
    }
    final dur = (durationSeconds ?? 0).toStringAsFixed(1);
    return '${channels ?? 0}ch · ${sampleRate ?? 0} Hz · ${bitsPerSample ?? 0}-bit · ${dur}s';
  }

  static String _fmtBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class PickedKeyFile {
  final String path;
  final String name;
  final int sizeBytes;
  final bool encrypted;

  const PickedKeyFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.encrypted,
  });

  factory PickedKeyFile.fromMap(Map<Object?, Object?> map) {
    return PickedKeyFile(
      path: map['path'] as String,
      name: map['name'] as String,
      sizeBytes: (map['sizeBytes'] as num).toInt(),
      encrypted: (map['encrypted'] as bool?) ?? false,
    );
  }
}

class EncodeResult {
  final String outputPath;
  final String outputName;
  final int outputSizeBytes;
  final int payloadBytes;
  final int elapsedMs;

  const EncodeResult({
    required this.outputPath,
    required this.outputName,
    required this.outputSizeBytes,
    required this.payloadBytes,
    required this.elapsedMs,
  });

  factory EncodeResult.fromMap(Map<Object?, Object?> map) {
    return EncodeResult(
      outputPath: map['outputPath'] as String,
      outputName: map['outputName'] as String,
      outputSizeBytes: (map['outputSizeBytes'] as num).toInt(),
      payloadBytes: (map['payloadBytes'] as num).toInt(),
      elapsedMs: (map['elapsedMs'] as num).toInt(),
    );
  }
}

class DecodeResult {
  final String message;
  final int elapsedMs;

  const DecodeResult({required this.message, required this.elapsedMs});

  factory DecodeResult.fromMap(Map<Object?, Object?> map) {
    return DecodeResult(
      message: map['message'] as String,
      elapsedMs: (map['elapsedMs'] as num).toInt(),
    );
  }
}

class GeneratedKeyPair {
  final String publicPath;
  final String publicName;
  final String publicPem;
  final String privatePath;
  final String privateName;
  final String privatePem;
  final bool encrypted;

  const GeneratedKeyPair({
    required this.publicPath,
    required this.publicName,
    required this.publicPem,
    required this.privatePath,
    required this.privateName,
    required this.privatePem,
    required this.encrypted,
  });

  factory GeneratedKeyPair.fromMap(Map<Object?, Object?> map) {
    return GeneratedKeyPair(
      publicPath: map['publicPath'] as String,
      publicName: map['publicName'] as String,
      publicPem: map['publicPem'] as String,
      privatePath: map['privatePath'] as String,
      privateName: map['privateName'] as String,
      privatePem: map['privatePem'] as String,
      encrypted: (map['encrypted'] as bool?) ?? false,
    );
  }
}

class StegoBridge {
  StegoBridge._();

  static const MethodChannel _ch = MethodChannel('com.sjjcnr.steganomail/engine');

  static Future<PickedMedia?> pickMedia(String mediaType) async {
    final res = await _ch.invokeMethod<Map<Object?, Object?>>('pickFile', {
      'role': mediaType,
      'mimeType': '*/*',
    });
    return res == null ? null : PickedMedia.fromMap(res);
  }

  static Future<PickedKeyFile?> pickKey({required bool isPublic}) async {
    final res = await _ch.invokeMethod<Map<Object?, Object?>>('pickFile', {
      'role': isPublic ? 'public_key' : 'private_key',
      'mimeType': '*/*',
    });
    return res == null ? null : PickedKeyFile.fromMap(res);
  }

  static Future<bool> saveFile({
    required String sourcePath,
    required String suggestedName,
    required String mimeType,
  }) async {
    final ok = await _ch.invokeMethod<bool>('saveFile', {
      'sourcePath': sourcePath,
      'suggestedName': suggestedName,
      'mimeType': mimeType,
    });
    return ok ?? false;
  }

  static Future<void> shareFile({
    required String path,
    required String mimeType,
    String subject = 'Secure Stego Attachment',
  }) async {
    await _ch.invokeMethod('shareFile', {
      'path': path,
      'mimeType': mimeType,
      'subject': subject,
    });
  }

  static Future<String> generatePassphrase({int length = 24}) async {
    final pwd = await _ch.invokeMethod<String>('generatePassphrase', {
      'length': length,
    });
    return pwd ?? '';
  }

  static Future<EncodeResult> symEncode({
    required String inputPath,
    required String originalName,
    required String mediaType,
    required String message,
    required String password,
  }) async {
    final res = await _ch.invokeMethod<Map<Object?, Object?>>('symEncode', {
      'inputPath': inputPath,
      'originalName': originalName,
      'mediaType': mediaType,
      'message': message,
      'password': password,
    });
    return EncodeResult.fromMap(res!);
  }

  static Future<DecodeResult> symDecode({
    required String inputPath,
    required String mediaType,
    required String password,
  }) async {
    final res = await _ch.invokeMethod<Map<Object?, Object?>>('symDecode', {
      'inputPath': inputPath,
      'mediaType': mediaType,
      'password': password,
    });
    return DecodeResult.fromMap(res!);
  }

  static Future<EncodeResult> asymEncode({
    required String inputPath,
    required String originalName,
    required String mediaType,
    required String message,
    required String publicKeyPath,
  }) async {
    final res = await _ch.invokeMethod<Map<Object?, Object?>>('asymEncode', {
      'inputPath': inputPath,
      'originalName': originalName,
      'mediaType': mediaType,
      'message': message,
      'publicKeyPath': publicKeyPath,
    });
    return EncodeResult.fromMap(res!);
  }

  static Future<DecodeResult> asymDecode({
    required String inputPath,
    required String mediaType,
    required String privateKeyPath,
    String? passphrase,
  }) async {
    final res = await _ch.invokeMethod<Map<Object?, Object?>>('asymDecode', {
      'inputPath': inputPath,
      'mediaType': mediaType,
      'privateKeyPath': privateKeyPath,
      'passphrase': passphrase,
    });
    return DecodeResult.fromMap(res!);
  }

  static Future<GeneratedKeyPair> generateKeyPair({
    required String prefix,
    String? passphrase,
  }) async {
    final res = await _ch.invokeMethod<Map<Object?, Object?>>('generateKeyPair', {
      'prefix': prefix,
      'passphrase': passphrase,
    });
    return GeneratedKeyPair.fromMap(res!);
  }

  static Future<void> sendEmail({
    required String senderEmail,
    required String senderPassword,
    required String smtpServer,
    required int smtpPort,
    required String receiverEmail,
    required String subject,
    required String bodyText,
    required String filePath,
    required String mimeType,
  }) async {
    await _ch.invokeMethod('sendEmail', {
      'senderEmail': senderEmail,
      'senderPassword': senderPassword,
      'smtpServer': smtpServer,
      'smtpPort': smtpPort,
      'receiverEmail': receiverEmail,
      'subject': subject,
      'bodyText': bodyText,
      'filePath': filePath,
      'mimeType': mimeType,
    });
  }

  static String formatFriendlyError(Object error) {
    if (error is PlatformException) {
      final msg = error.message ?? '';
      switch (error.code) {
        case 'CAPACITY_ERROR':
          final needed = RegExp(r'needed_bytes=(\d+)').firstMatch(msg)?.group(1) ?? '?';
          final avail = RegExp(r'available_bytes=(\d+)').firstMatch(msg)?.group(1) ?? '?';
          return 'Carrier too small: needs $needed bytes, cover holds $avail bytes. Use a larger PNG/WAV or shorten your message.';
        case 'INVALID_TAG':
          return 'Integrity check failed (InvalidTag)! Verify that you selected the encoded _stego file (not the original cover), entered the exact password, and did not compress the file in transit.';
        case 'INVALID_STEGO_STRUCTURE':
          return 'No valid Steganomail payload header found in this carrier (wrong mode, unembedded file, or corrupted bits).';
        case 'STEGO_MEDIA_TOO_SMALL':
          return 'Carrier file is smaller than the minimum 2,080-slot asymmetric header.';
        case 'PRIVATE_KEY_IN_PUBLIC_SLOT':
          return 'Security block: you loaded a PRIVATE key into the Public Key slot.';
        case 'PUBLIC_KEY_IN_PRIVATE_SLOT':
          return 'Wrong key: you loaded a PUBLIC key into the Private Key slot.';
        case 'INVALID_PUBLIC_KEY':
          return 'Selected file is not a valid PEM Public Key (BEGIN PUBLIC KEY).';
        case 'INVALID_PRIVATE_KEY':
          return 'Selected file is not a valid PKCS#8 PEM Private Key.';
        case 'PASSPHRASE_REQUIRED':
          return 'This private key is passphrase-protected. Enter the key passphrase to unlock it.';
        case 'BAD_KEY_PASSPHRASE':
          return 'Could not unlock private key — check the passphrase.';
        case 'RSA_DECRYPT_FAILED':
          return 'RSA session key decryption failed — wrong private key or tampered stego header.';
        case 'INVALID_WAV_FILE':
          return 'File is not a valid RIFF/WAVE audio file.';
        case 'UNSUPPORTED_WAV_FORMAT':
          return 'Only uncompressed PCM WAV audio is supported.';
        default:
          return msg.isNotEmpty ? msg : 'Operation failed (${error.code}).';
      }
    }
    return error.toString();
  }
}
