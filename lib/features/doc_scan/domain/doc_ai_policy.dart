/// Whether a document type may ever reach an AI reader.
/// A future `privateEngineOnly` arrives with a self-hosted engine flag.
enum DocAiPolicy { allowed, never }

/// Where a reader runs. The pipeline filters on this, never on class names.
enum ReaderKind { onDevice, ai }

/// Which reader produced a draft (shown in review, used by learning).
enum DraftSource { profile, onDeviceParser, provider, cloudAi, machineReadable }
