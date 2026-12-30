import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_material_provider.dart';

class AddMaterialScreen extends ConsumerStatefulWidget {
  const AddMaterialScreen({super.key});

  static const routeName = '/add-material';

  @override
  ConsumerState<AddMaterialScreen> createState() => _AddMaterialScreenState();
}

class _AddMaterialScreenState extends ConsumerState<AddMaterialScreen> {
  PlatformFile? _selectedFile;
  String? _error;

  Future<void> _pickAudio() async {
    setState(() => _error = null);
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['wav', 'mp3', 'm4a'],
        withData: false,
      );
    } on PlatformException {
      if (!mounted) {
        return;
      }
      setState(
        () => _error = '音声を選択できませんでした。もう一度お試しください。',
      );
      return;
    }
    final selectedResult = result;
    if (!mounted || selectedResult == null) {
      return;
    }
    setState(() => _selectedFile = selectedResult.files.single);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AddMaterialState>(addMaterialProvider, (_, next) {
      if (next.status == AddMaterialStatus.completed &&
          Navigator.of(context).canPop()) {
        if (next.warning != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(next.warning!)),
          );
        }
        Navigator.of(context).pop();
      }
    });
    final addState = ref.watch(addMaterialProvider);
    final file = _selectedFile;
    return Scaffold(
      appBar: AppBar(
        title: const Text('学習教材を追加'),
        leading: IconButton(
          tooltip: '教材一覧へ戻る',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              '音声データのみをアップロードしてください。',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text('対応形式: WAV / MP3 / M4A'),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _pickAudio,
              icon: const Icon(Icons.upload_file),
              label: const Text('音声を選択'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),
            const SizedBox(height: 16),
            if (file != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${file.extension?.toUpperCase() ?? "不明"} · '
                        '${_formatBytes(file.size)}',
                      ),
                    ],
                  ),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),
            ],
            const SizedBox(height: 24),
            const Card(
              color: Color(0xFFFFF4E5),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Gemini処理時のみ、FastAPI backendへ通信します。\n'
                  '保存済み教材はオフラインで利用できます。',
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: file?.path == null ||
                      addState.status == AddMaterialStatus.uploading ||
                      addState.status == AddMaterialStatus.processing ||
                      addState.status == AddMaterialStatus.downloading ||
                      addState.status == AddMaterialStatus.saving
                  ? null
                  : () {
                      final title = file!.name
                          .split('.')
                          .first
                          .trim();
                      ref.read(addMaterialProvider.notifier).process(
                            file.path!,
                            title.isEmpty ? '学習教材' : title,
                          );
                    },
              child: const Text('英文テキストを作成'),
            ),
            if (addState.status == AddMaterialStatus.uploading)
              LinearProgressIndicator(value: addState.uploadProgress),
            if (addState.status == AddMaterialStatus.processing)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(),
              ),
            if (addState.status == AddMaterialStatus.downloading)
              LinearProgressIndicator(value: addState.downloadProgress),
            if (addState.status == AddMaterialStatus.saving)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(),
              ),
            if (addState.error != null) ...[
              const SizedBox(height: 16),
              Text(
                addState.error!,
                style: const TextStyle(color: Colors.red),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
