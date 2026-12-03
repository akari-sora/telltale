/// Byte comparison of the opened ROM file with a second file.
///
/// The comparison is against the file as it was opened, not against the
/// working copy with its edits.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/core/address_interval.dart';
import '../../ecu_studio/rom/definition/rom_definition.dart';
import '../../ecu_studio/rom/image/rom_compare.dart';
import '../../ecu_studio/rom/image/rom_image.dart';
import 'rom_studio_definition.dart';
import 'rom_studio_image.dart';
import 'rom_studio_seams.dart';

/// How many differing intervals the comparison lists.
const int romStudioCompareListedIntervals = 50;

/// A differing run of bytes and the tables whose footprint it touches.
final class RomStudioAttributedDifference {
  RomStudioAttributedDifference(this.interval, List<String> tables)
    : tables = List.unmodifiable(tables);

  final AddressInterval interval;

  /// Table names in definition order, each once. Empty when no table of the
  /// loaded definition covers any byte of [interval].
  final List<String> tables;
}

/// Names, for each of [intervals], the tables whose data or axis bytes
/// overlap it.
List<RomStudioAttributedDifference> attributeRomDifferences(
  List<AddressInterval> intervals,
  List<TableFootprint> footprints,
) => [
  for (final interval in intervals)
    RomStudioAttributedDifference(interval, [
      ...{
        for (final footprint in footprints)
          if (footprint.interval.overlaps(interval)) footprint.tableName,
      },
    ]),
];

final class RomStudioCompareState {
  const RomStudioCompareState({
    this.busy = false,
    this.otherFileName,
    this.otherLength,
    this.otherSha256,
    this.comparison,
    this.listed = const [],
    this.definitionLoaded = false,
    this.rejection,
    this.failure,
  });

  final bool busy;
  final String? otherFileName;
  final int? otherLength;
  final String? otherSha256;
  final RomComparison? comparison;

  /// The first [romStudioCompareListedIntervals] differing intervals.
  final List<RomStudioAttributedDifference> listed;

  /// Whether [listed] was attributed against a definition.
  final bool definitionLoaded;
  final RomImageRejection? rejection;
  final RomStudioFileFailure? failure;
}

final class RomStudioCompareController extends Notifier<RomStudioCompareState> {
  @override
  RomStudioCompareState build() {
    // A different base image or definition makes an earlier result stale.
    ref.watch(romStudioImageProvider.select((state) => state.image));
    ref.watch(romStudioDefinitionProvider.select((state) => state.resolved));
    return const RomStudioCompareState();
  }

  /// Asks for a second ROM file and compares it with the opened one.
  Future<void> pickAndCompare() async {
    final base = ref.read(romStudioImageProvider).image;
    if (state.busy || base == null) return;
    state = const RomStudioCompareState(busy: true);
    final RomStudioPickedFile? picked;
    try {
      picked = await ref
          .read(romStudioFilePickerProvider)
          .pickOne(RomStudioPickKind.romImage);
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = RomStudioCompareState(
        failure: error is EcuStudioPickIncomplete
            ? RomStudioFileFailure.pickIncomplete
            : RomStudioFileFailure.pickerFailed,
      );
      return;
    }
    if (!ref.mounted) {
      await romStudioDiscardAll([?picked]);
      return;
    }
    if (picked == null) {
      state = const RomStudioCompareState();
      return;
    }
    try {
      await _compareWith(picked, base);
    } finally {
      // Every path, a refusal unread included: the platform's copy goes.
      await romStudioDiscardAll([picked]);
    }
  }

  Future<void> _compareWith(RomStudioPickedFile picked, RomImage base) async {
    final declared = picked.length;
    if (declared != null && declared > RomImage.maxLength) {
      state = RomStudioCompareState(
        otherFileName: romStudioBaseName(picked.name),
        rejection: RomImageRejection.oversize,
      );
      return;
    }
    final RomImage other;
    try {
      final bytes = await picked.read(RomImage.maxLength);
      // A cut-off read is not a shorter ROM to compare with.
      if (declared != null && bytes.length != declared) {
        if (!ref.mounted) return;
        state = RomStudioCompareState(
          otherFileName: romStudioBaseName(picked.name),
          failure: RomStudioFileFailure.lengthMismatch,
        );
        return;
      }
      other = RomImage.fromBytes(bytes);
    } on EcuStudioReadLimitExceeded {
      if (!ref.mounted) return;
      state = RomStudioCompareState(
        otherFileName: romStudioBaseName(picked.name),
        rejection: RomImageRejection.oversize,
      );
      return;
    } on RomImageRejected catch (rejected) {
      if (!ref.mounted) return;
      state = RomStudioCompareState(
        otherFileName: romStudioBaseName(picked.name),
        rejection: rejected.reason,
      );
      return;
    } on Object {
      if (!ref.mounted) return;
      state = RomStudioCompareState(
        otherFileName: romStudioBaseName(picked.name),
        failure: RomStudioFileFailure.readFailed,
      );
      return;
    }
    if (!ref.mounted) return;
    // The inputs are read again: they may have changed during the read.
    final current = ref.read(romStudioImageProvider).image;
    if (!identical(current, base)) {
      state = const RomStudioCompareState();
      return;
    }
    final definition = ref.read(romStudioDefinitionProvider).resolved;
    final comparison = compareImages(base, other);
    final first = comparison.differingIntervals
        .take(romStudioCompareListedIntervals)
        .toList();
    state = RomStudioCompareState(
      otherFileName: romStudioBaseName(picked.name),
      otherLength: other.length,
      otherSha256: other.sha256,
      comparison: comparison,
      listed: List.unmodifiable(
        attributeRomDifferences(first, definition?.footprints ?? const []),
      ),
      definitionLoaded: definition != null,
    );
  }
}

final romStudioCompareProvider =
    NotifierProvider.autoDispose<
      RomStudioCompareController,
      RomStudioCompareState
    >(RomStudioCompareController.new);
