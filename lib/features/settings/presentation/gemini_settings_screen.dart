import 'package:flutter/material.dart';

class GeminiSettingsScreen extends StatefulWidget {
  const GeminiSettingsScreen({super.key});

  static const routeName = '/settings/gemini';

  @override
  State<GeminiSettingsScreen> createState() => _GeminiSettingsScreenState();
}

class _GeminiSettingsScreenState extends State<GeminiSettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _modelController =
      TextEditingController(text: 'gemini-flash-lite-latest');
  final _maxAudioSizeController = TextEditingController(text: '20');
  bool _apiKeyVisible = false;

  @override
  void dispose() {
    _apiKeyController.dispose();
    _modelController.dispose();
    _maxAudioSizeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gemini接続設定'),
        leading: IconButton(
          tooltip: '元の画面へ戻る',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Gemini接続テスト',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              '入力したAPIキーはこの画面のメモリ上だけで保持します。\n'
              'サーバー・backend・共有ストレージへ保存しません。',
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _apiKeyController,
              obscureText: !_apiKeyVisible,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'GEMINI_API_KEY',
                hintText: 'Gemini APIキーを入力',
                suffixIcon: IconButton(
                  tooltip: _apiKeyVisible ? 'APIキーを隠す' : 'APIキーを表示',
                  onPressed: () {
                    setState(() => _apiKeyVisible = !_apiKeyVisible);
                  },
                  icon: Icon(
                    _apiKeyVisible ? Icons.visibility_off : Icons.visibility,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _modelController,
              decoration: const InputDecoration(
                labelText: 'GEMINI_MODEL',
                hintText: 'gemini-flash-lite-latest',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _maxAudioSizeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'MAX_AUDIO_SIZE_MB',
                hintText: '20',
                suffixText: 'MB',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: null,
              child: const Text('接続テスト'),
            ),
            const SizedBox(height: 16),
            const Card(
              color: Color(0xFFFFF4E5),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  '接続テストは後続のbackend/frontend実装後に有効化します。\n'
                  '現在はUI入力・表示切替のみ利用できます。',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
