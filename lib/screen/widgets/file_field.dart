import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';

/// Opens the system file picker and returns the chosen file (with bytes).
Future<Attachment?> pickAttachment(BuildContext context, {List<String>? extensions}) async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: extensions == null ? FileType.any : FileType.custom,
      allowedExtensions: extensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final f = result.files.first;
    return Attachment(name: f.name, size: f.size, bytes: f.bytes);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open file picker: $e')));
    }
    return null;
  }
}

/// Upload row: shows the chosen file or a "Choose file" button.
class FileField extends StatelessWidget {
  final String label;
  final Attachment? value;
  final ValueChanged<Attachment?> onChanged;
  final List<String>? extensions;
  final bool required;

  const FileField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.extensions,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(value == null ? Icons.upload_file : Icons.insert_drive_file,
              color: value == null ? AppColors.muted : AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$label${required ? ' *' : ''}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                Text(value == null ? 'No file chosen' : '${value!.name}  (${value!.sizeLabel})',
                    overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          if (value != null)
            IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => onChanged(null),
            ),
          TextButton(
            onPressed: () async {
              final f = await pickAttachment(context, extensions: extensions);
              if (f != null) onChanged(f);
            },
            child: Text(value == null ? 'Choose file' : 'Replace'),
          ),
        ],
      ),
    );
  }
}

/// Displays an attachment: image preview when possible, otherwise a file tile.
class AttachmentView extends StatelessWidget {
  final Attachment attachment;
  final double height;
  const AttachmentView(this.attachment, {super.key, this.height = 160});

  @override
  Widget build(BuildContext context) {
    if (attachment.isImage && attachment.bytes != null && attachment.bytes!.length > 64) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          attachment.bytes!,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _tile(),
        ),
      );
    }
    return _tile();
  }

  Widget _tile() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(attachment.isImage ? Icons.image_outlined : Icons.description_outlined, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(attachment.name, overflow: TextOverflow.ellipsis)),
            Text(attachment.sizeLabel, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
      );
}
