import '../../../core/data/attachments/picker/image_byte_source.dart';

/// How many pages a document has and what each is called.
final class PagePlan {
  const PagePlan({
    required this.minPages,
    this.maxPages,
    this.pageLabels = const [],
  });

  final int minPages;

  /// Null means unbounded.
  final int? maxPages;
  final List<String> pageLabels;

  /// Keeps at most [maxPages] pages in scan order; the rest are counted, not
  /// silently dropped, so the screen can say they were ignored.
  AssignedPages assign(List<PickedImageBytes> scanned) {
    final max = maxPages;
    final kept = (max == null || scanned.length <= max)
        ? List<PickedImageBytes>.of(scanned)
        : scanned.sublist(0, max);
    return AssignedPages(kept, scanned.length - kept.length);
  }
}

final class AssignedPages {
  const AssignedPages(this.pages, this.ignoredCount);

  /// At most `maxPages`, scan order kept.
  final List<PickedImageBytes> pages;

  /// `scanned.length - pages.length`.
  final int ignoredCount;

  /// Null when that page was not scanned.
  PickedImageBytes? at(int index) =>
      index >= 0 && index < pages.length ? pages[index] : null;
}
