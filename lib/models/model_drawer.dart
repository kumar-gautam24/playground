import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import '../env.dart';
import 'model_catalog.dart';
import 'playground_controller.dart';

/// Side nav: lists models with download / select / delete actions.
class ModelDrawer extends StatelessWidget {
  final PlaygroundController controller;
  const ModelDrawer({required this.controller, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Models', style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Download a model to use it. Tap a downloaded model to '
                    'switch.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                children: [
                  for (final m in kModels)
                    ModelTile(controller: controller, model: m),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: AppSpacing.screenPadding,
              child: Text(
                kHfToken.isEmpty
                    ? 'Public models work as-is. Pass --dart-define HF_TOKEN '
                        'for gated models (Gemma).'
                    : 'Token set ✓  ·  models run fully offline.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A single model row: status chips + download / use / delete controls.
class ModelTile extends StatelessWidget {
  final PlaygroundController controller;
  final PlaygroundModel model;
  const ModelTile({required this.controller, required this.model, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final installed = controller.isInstalled(model);
    final isActive = controller.active.id == model.id;
    final isDownloading = controller.downloadingId == model.id;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isActive ? theme.colorScheme.primaryContainer : null,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    model.name,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (isActive)
                  Icon(Icons.check_circle_rounded,
                      size: 18, color: theme.colorScheme.primary),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                _chip(theme, model.size),
                _chip(
                  theme,
                  model.supportsImage ? 'Multimodal' : 'Text only',
                  highlight: model.supportsImage,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (isDownloading)
              _downloadingControls(theme)
            else if (installed)
              _installedControls(context, theme, isActive)
            else
              _downloadButton(theme),
          ],
        ),
      ),
    );
  }

  Widget _chip(ThemeData theme, String label, {bool highlight = false}) {
    final color = highlight
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _downloadButton(ThemeData theme) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.tonalIcon(
        onPressed: controller.downloadingId != null
            ? null
            : () => controller.download(model),
        icon: const Icon(Icons.download_rounded, size: 18),
        label: const Text('Download'),
      ),
    );
  }

  Widget _downloadingControls(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Downloading… ${controller.progress}%',
                  style: theme.textTheme.bodySmall),
            ),
            GestureDetector(
              onTap: controller.cancelDownload,
              child: Text('Cancel',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: theme.colorScheme.primary)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        LinearProgressIndicator(
          value: controller.progress <= 0 ? null : controller.progress / 100,
        ),
      ],
    );
  }

  Widget _installedControls(
      BuildContext context, ThemeData theme, bool isActive) {
    return Row(
      children: [
        if (!isActive)
          FilledButton.tonal(
            onPressed: () {
              controller.select(model);
              Navigator.of(context).pop();
            },
            child: const Text('Use'),
          )
        else
          Text('In use',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              )),
        const Spacer(),
        IconButton(
          tooltip: 'Delete download',
          onPressed: () => _confirmDelete(context),
          icon: Icon(Icons.delete_outline_rounded,
              color: theme.colorScheme.error),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${model.name}?'),
        content: Text('Frees ${model.size}. You can download it again later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await controller.delete(model);
  }
}
