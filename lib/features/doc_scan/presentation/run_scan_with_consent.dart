import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/llm/contract/contract.dart';
import '../../../core/llm/engines/engine_selector.dart';
import '../../../core/llm/engines/llm_engine_registry.dart';
import '../../../core/llm/ui/llm_consent_sheet.dart';
import '../../../core/llm/ui/llm_error_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/document_type.dart';
import '../domain/receipts/service/receipt_draft.dart';
import '../domain/scan_outcome.dart';

/// What a scan attempt produced: an outcome, or a user-facing message.
sealed class ScanAttempt<D extends DocDraft> {
  const ScanAttempt();
}

final class ScanAttemptOutcome<D extends DocDraft> extends ScanAttempt<D> {
  const ScanAttemptOutcome(this.outcome);
  final ScanOutcome<D> outcome;
}

final class ScanAttemptMessage<D extends DocDraft> extends ScanAttempt<D> {
  const ScanAttemptMessage(this.message);
  final String message;
}

/// Runs [run]; on [LlmConsentRequired] asks for consent and retries once.
/// Returns null only when the user declined consent or the context was
/// unmounted; every other stop is a message, so a scan never ends silently.
Future<ScanAttempt<D>?> runScanWithConsent<D extends DocDraft>(
  BuildContext context,
  WidgetRef ref,
  Future<ScanOutcome<D>> Function() run, {
  String purpose = 'receipts',
}) async {
  final l = AppLocalizations.of(context);
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      return ScanAttemptOutcome<D>(await run());
    } on LlmConsentRequired {
      if (!context.mounted) return null;
      if (attempt > 0) {
        return ScanAttemptMessage<D>(
          'Could not scan the receipt: the AI permission was not saved. '
          'Try again.',
        );
      }
      final engine = selectEngine(
        ref.read(llmEngineSettingsProvider),
        purpose: purpose,
      );
      if (engine == null) {
        return ScanAttemptMessage<D>(
          'Could not scan the receipt: no AI provider is set up for '
          'receipts.',
        );
      }
      if (!await showLlmConsentSheet(context, engine)) return null;
      if (!context.mounted) return null;
    } on LlmException catch (e) {
      return ScanAttemptMessage<D>(llmErrorMessage(e, l));
    } on ReceiptExtractionException catch (e) {
      return ScanAttemptMessage<D>(e.message);
    } catch (e) {
      return ScanAttemptMessage<D>('Could not scan the receipt: $e');
    }
  }
  return null;
}
