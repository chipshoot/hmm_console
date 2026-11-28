import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/llm/engines/engine_selector.dart';
import '../../../core/llm/engines/llm_engine_registry.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/settings/settings_controller.dart';
import '../domain/receipts/service/receipt_draft.dart';
import '../providers/receipt_extractor_providers.dart';

/// The display name of a receipt reading mode.
String receiptModeLabel(AppLocalizations l, ReceiptExtractorMode mode) =>
    switch (mode) {
      ReceiptExtractorMode.onDevice => l.receiptOnDevice,
      ReceiptExtractorMode.cloudAi => l.receiptCloudAi,
      ReceiptExtractorMode.provider => l.receiptProvider,
    };

/// Settings control for the receipt-extraction preference. Selecting Cloud AI
/// the first time shows a one-time consent sheet (the receipt is uploaded to
/// the backend); on-device keeps everything on-device.
class ReceiptExtractionSettingsSection extends ConsumerWidget {
  const ReceiptExtractionSettingsSection({super.key});

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    ReceiptExtractorMode mode,
  ) async {
    final l = AppLocalizations.of(context);
    if (mode == ReceiptExtractorMode.cloudAi) {
      final consented = (await ref.read(
        settingsProvider.future,
      )).receiptCloudConsent;
      if (!consented) {
        if (!context.mounted) return;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l.receiptCloudAiTitle),
            content: Text(l.receiptCloudAiBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l.receiptEnableCloudAi),
              ),
            ],
          ),
        );
        if (ok != true) return;
        await ref.read(settingsProvider.notifier).setReceiptCloudConsent(true);
      }
    }
    if (mode == ReceiptExtractorMode.provider) {
      // On a cold start this may be the first read: wait for the stored
      // engines instead of seeing the empty default.
      await ref.read(llmEngineSettingsProvider.notifier).ready;
      final engine = selectEngine(
        ref.read(llmEngineSettingsProvider),
        purpose: 'receipts',
      );
      if (engine == null) {
        if (!context.mounted) return;
        await context.pushNamed(RouterNames.aiProviders.name);
        return;
      }
    }
    await ref.read(receiptExtractorModeProvider.notifier).setMode(mode);
  }

  static bool get _providerModeAvailable =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final mode = ref.watch(receiptExtractorModeProvider);
    final theme = Theme.of(context);
    // Which provider "My AI provider" means, chosen in AI providers.
    final engine = selectEngine(
      ref.watch(llmEngineSettingsProvider),
      purpose: 'receipts',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.receiptScanSectionTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(l.receiptScanSectionHint, style: theme.textTheme.bodySmall),
        RadioGroup<ReceiptExtractorMode>(
          groupValue: mode,
          onChanged: (v) {
            if (v != null) _select(context, ref, v);
          },
          child: Column(
            children: [
              RadioListTile<ReceiptExtractorMode>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: ReceiptExtractorMode.onDevice,
                title: Text(l.receiptOnDevice),
                subtitle: Text(l.receiptOnDeviceSubtitle),
              ),
              if (ref.watch(receiptCloudAiAvailableProvider))
                RadioListTile<ReceiptExtractorMode>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: ReceiptExtractorMode.cloudAi,
                  title: Text(l.receiptCloudAi),
                  subtitle: Text(l.receiptCloudAiSubtitle),
                ),
              if (_providerModeAvailable)
                RadioListTile<ReceiptExtractorMode>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: ReceiptExtractorMode.provider,
                  title: Text(l.receiptProvider),
                  subtitle: Text(
                    engine == null
                        ? l.receiptProviderSubtitle
                        : '${l.receiptProviderSubtitle}\n'
                              '${l.receiptProviderUsing(engine.label)}',
                  ),
                ),
            ],
          ),
        ),
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(l.docScanProfilesTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.pushNamed(RouterNames.scanProfiles.name),
        ),
      ],
    );
  }
}
