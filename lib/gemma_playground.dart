import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:image_picker/image_picker.dart';

import 'constants/app_spacing.dart';
import 'theme/app_theme.dart';
import 'models/gemma_service.dart';
import 'models/model_catalog.dart';
import 'models/model_drawer.dart';
import 'models/playground_controller.dart';

/// Standalone multi-model chat + image analysis playground.
/// Model download / select / delete lives in playground/models/.
class GemmaPlaygroundApp extends StatelessWidget {
  const GemmaPlaygroundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gemma Playground',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      builder: (context, child) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      ),
      home: const _ChatScreen(),
    );
  }
}

// --- Chat models ------------------------------------------------------------

enum _Role { user, assistant }

class _Msg {
  final _Role role;
  final String text;
  final Uint8List? image;
  final String? loadingLabel;
  const _Msg(this.role, this.text, [this.image, this.loadingLabel]);
}

// --- Chat screen ------------------------------------------------------------

class _ChatScreen extends StatefulWidget {
  const _ChatScreen();

  @override
  State<_ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<_ChatScreen> {
  final PlaygroundController _c = PlaygroundController(GemmaService());

  final _picker = ImagePicker();
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _messages = [];

  Uint8List? _pendingImage;
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _c.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 90,
    );
    final bytes = await file?.readAsBytes();
    if (bytes != null) setState(() => _pendingImage = bytes);
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _pendingImage == null) return;

    final image = _pendingImage;
    setState(() {
      _messages.add(_Msg(_Role.user, text, image));
      _messages.add(_Msg(
        _Role.assistant,
        '',
        null,
        image != null ? 'Analyzing image…' : 'Thinking…',
      ));
      _controller.clear();
      _pendingImage = null;
      _sending = true;
    });
    _toBottom();

    final i = _messages.length - 1;
    try {
      final buffer = StringBuffer();
      await for (final token in _c.sendStream(text, image: image)) {
        buffer.write(token);
        setState(() => _messages[i] = _Msg(_Role.assistant, buffer.toString()));
        _toBottom();
      }
    } catch (e) {
      setState(() => _messages[i] = _Msg(_Role.assistant, '⚠️ $e'));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return Scaffold(
          drawer: ModelDrawer(controller: _c),
          appBar: AppBar(
            title: Text(_c.active.name),
            actions: [
              IconButton(
                tooltip: 'New chat',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _c.ready
                    ? () async {
                        await _c.resetChat();
                        setState(_messages.clear);
                      }
                    : null,
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (_c.downloadingId != null) _downloadBar(theme),
                if (_c.loadingModel) _loadingBar(theme),
                if (_c.error != null) _errorBar(theme, _c.error!),
                Expanded(
                  child: _messages.isEmpty
                      ? _empty(theme)
                      : ListView.builder(
                          controller: _scroll,
                          padding: AppSpacing.screenPadding,
                          itemCount: _messages.length,
                          itemBuilder: (_, i) => _bubble(theme, _messages[i]),
                        ),
                ),
                _inputBar(theme),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Status bars ---

  Widget _downloadBar(ThemeData theme) {
    final p = _c.progress;
    final model = kModels.firstWhere((m) => m.id == _c.downloadingId);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Downloading ${model.name}… $p%',
                    style: theme.textTheme.labelMedium),
              ),
              GestureDetector(
                onTap: _c.cancelDownload,
                child: Text('Cancel',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: theme.colorScheme.primary)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          LinearProgressIndicator(value: p <= 0 ? null : p / 100),
        ],
      ),
    );
  }

  Widget _loadingBar(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('Loading ${_c.active.name}…',
              style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }

  Widget _errorBar(ThemeData theme, String msg) {
    return Container(
      width: double.infinity,
      color: theme.colorScheme.errorContainer,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Text(
        msg,
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.onErrorContainer),
      ),
    );
  }

  // --- Empty state ---

  Widget _empty(ThemeData theme) {
    final installed = _c.isInstalled(_c.active);
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt_rounded, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(_c.active.name, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              !installed
                  ? 'Not downloaded yet. Open the menu to download it.'
                  : _c.active.supportsImage
                      ? 'Ask a question or attach an image to analyze.'
                      : 'Ask a question. (This model is text only.)',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (!installed) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: _c.downloadingId != null
                    ? null
                    : () => _c.download(_c.active),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text('Download (${_c.active.size})'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --- Bubbles ---

  Widget _loadingRow(ThemeData theme, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(label,
              style: theme.textTheme.bodyMedium?.copyWith(color: color)),
        ),
      ],
    );
  }

  Widget _markdown(ThemeData theme, String data, Color textColor) {
    final base = theme.textTheme.bodyMedium?.copyWith(color: textColor);
    return MarkdownBody(
      data: data,
      shrinkWrap: true,
      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
        p: base,
        strong: base?.copyWith(fontWeight: FontWeight.w700),
        em: base?.copyWith(fontStyle: FontStyle.italic),
        listBullet: base,
        h1: theme.textTheme.titleLarge?.copyWith(color: textColor),
        h2: theme.textTheme.titleMedium?.copyWith(color: textColor),
        h3: theme.textTheme.titleSmall?.copyWith(color: textColor),
        code: theme.textTheme.bodySmall
            ?.copyWith(color: textColor, fontFamily: 'monospace'),
      ),
    );
  }

  Widget _bubble(ThemeData theme, _Msg m) {
    final isUser = m.role == _Role.user;
    final color = isUser
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
    final textColor =
        isUser ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.image != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
                child: Image.memory(m.image!, fit: BoxFit.cover),
              ),
              if (m.text.isNotEmpty) const SizedBox(height: AppSpacing.sm),
            ],
            if (m.text.isEmpty && m.loadingLabel != null)
              _loadingRow(theme, m.loadingLabel!, textColor)
            else if (m.text.isNotEmpty)
              isUser
                  ? Text(m.text,
                      style:
                          theme.textTheme.bodyMedium?.copyWith(color: textColor))
                  : _markdown(theme, m.text, textColor),
          ],
        ),
      ),
    );
  }

  // --- Input bar ---

  Widget _inputBar(ThemeData theme) {
    final canType = _c.ready && !_sending;
    final canAttach = canType && _c.active.supportsImage;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border:
            Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_pendingImage != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.chipRadius),
                      child: Image.memory(_pendingImage!,
                          width: 72, height: 72, fit: BoxFit.cover),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: GestureDetector(
                        onTap: () => setState(() => _pendingImage = null),
                        child: Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.error,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close,
                              size: 16, color: theme.colorScheme.onError),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: [
              IconButton(
                tooltip: _c.active.supportsImage
                    ? 'Attach image'
                    : 'This model is text only',
                onPressed: canAttach ? _attach : null,
                icon: const Icon(Icons.image_outlined),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: canType,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => canType ? _send() : null,
                  decoration: InputDecoration(
                    hintText: _c.ready
                        ? 'Message ${_c.active.name}…'
                        : 'Download a model to start…',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                onPressed: canType ? _send : null,
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
