import 'dart:typed_data';

/// A file uploaded by a user (document, evidence or media).
class Attachment {
  final String name;
  final int size;
  final Uint8List? bytes;

  const Attachment({required this.name, required this.size, this.bytes});

  String get extension {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }

  bool get isImage => const ['png', 'jpg', 'jpeg', 'gif', 'webp'].contains(extension);

  String get sizeLabel {
    if (size >= 1024 * 1024) return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (size >= 1024) return '${(size / 1024).toStringAsFixed(0)} KB';
    return '$size B';
  }
}
