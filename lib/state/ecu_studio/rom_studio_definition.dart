/// The imported definition files, the definition ids found in them and the
/// one the operator chose.
///
/// Parsing a multi-megabyte XML set and resolving an inheritance chain run
/// through [romStudioBackgroundRunnerProvider], away from the UI isolate.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/core/content_hash.dart';
import '../../ecu_studio/rom/definition/definition_xml.dart';
import '../../ecu_studio/rom/definition/rom_definition.dart';
import 'rom_studio_seams.dart';

/// One imported definition file as the screen lists it.
final class RomStudioDefinitionFile {
  const RomStudioDefinitionFile({
    required this.name,
    required this.length,
    required this.sha256,
  });

  final String name;
  final int length;
  final String sha256;
}

/// Why the last import or choice was refused.
final class RomStudioDefinitionProblem {
  const RomStudioDefinitionProblem.rejected(
    DefinitionFailure this.rejection, {
    this.file,
    this.subject,
  }) : failure = null;
  const RomStudioDefinitionProblem.failed(RomStudioFileFailure this.failure)
    : rejection = null,
      file = null,
      subject = null;

  final DefinitionFailure? rejection;

  /// File name the rejection names, when it names one.
  final String? file;

  /// Definition id or reference the rejection names, when it names one.
  final String? subject;
  final RomStudioFileFailure? failure;
}

final class RomStudioDefinitionState {
  const RomStudioDefinitionState({
    this.busy = false,
    this.files = const [],
    this.romIds = const [],
    this.selectedId,
    this.resolved,
    this.problem,
  });

  final bool busy;
  final List<RomStudioDefinitionFile> files;

  /// Every definition id in the set, sorted.
  final List<String> romIds;
  final String? selectedId;
  final ResolvedRomDefinition? resolved;
  final RomStudioDefinitionProblem? problem;
}

/// Result of parsing a set in the background.
final class RomStudioDefinitionParse {
  const RomStudioDefinitionParse.ok(
    DefinitionSet this.set,
    List<RomStudioDefinitionFile> this.files,
  ) : failure = null;
  const RomStudioDefinitionParse.failed(DefinitionException this.failure)
    : set = null,
      files = null;

  final DefinitionSet? set;
  final List<RomStudioDefinitionFile>? files;
  final DefinitionException? failure;
}

/// Parses [files] and hashes each one. Top level, so it can run in an isolate.
RomStudioDefinitionParse parseRomStudioDefinitionFiles(
  Map<String, Uint8List> files,
) {
  try {
    final set = DefinitionSet.parse(files);
    return RomStudioDefinitionParse.ok(set, [
      for (final entry in files.entries)
        RomStudioDefinitionFile(
          name: entry.key,
          length: entry.value.length,
          sha256: sha256Hex(entry.value),
        ),
    ]);
  } on DefinitionException catch (failure) {
    return RomStudioDefinitionParse.failed(failure);
  }
}

RomStudioDefinitionParse Function() _parseTask(Map<String, Uint8List> files) =>
    () => parseRomStudioDefinitionFiles(files);

/// Result of resolving one definition id in the background.
final class RomStudioDefinitionResolve {
  const RomStudioDefinitionResolve.ok(ResolvedRomDefinition this.resolved)
    : failure = null;
  const RomStudioDefinitionResolve.failed(DefinitionException this.failure)
    : resolved = null;

  final ResolvedRomDefinition? resolved;
  final DefinitionException? failure;
}

RomStudioDefinitionResolve resolveRomStudioDefinition(
  DefinitionSet set,
  String id,
) {
  try {
    return RomStudioDefinitionResolve.ok(set.resolve(id));
  } on DefinitionException catch (failure) {
    return RomStudioDefinitionResolve.failed(failure);
  }
}

RomStudioDefinitionResolve Function() _resolveTask(
  DefinitionSet set,
  String id,
) =>
    () => resolveRomStudioDefinition(set, id);

final class RomStudioDefinitionController
    extends Notifier<RomStudioDefinitionState> {
  Map<String, Uint8List> _bytes = const {};
  DefinitionSet? _set;

  @override
  RomStudioDefinitionState build() {
    _bytes = const {};
    _set = null;
    return const RomStudioDefinitionState();
  }

  RomStudioDefinitionState _copy({
    bool? busy,
    RomStudioDefinitionProblem? problem,
  }) => RomStudioDefinitionState(
    busy: busy ?? state.busy,
    files: state.files,
    romIds: state.romIds,
    selectedId: state.selectedId,
    resolved: state.resolved,
    problem: problem,
  );

  void _fail(RomStudioDefinitionProblem problem) {
    state = _copy(busy: false, problem: problem);
  }

  /// Asks for one or more definition files and adds them to the set. A set
  /// that is refused leaves the previous set untouched.
  Future<void> importFiles() async {
    if (state.busy) return;
    state = _copy(busy: true, problem: state.problem);
    final List<RomStudioPickedFile> picked;
    try {
      picked = await ref
          .read(romStudioFilePickerProvider)
          .pickMany(RomStudioPickKind.definition);
    } on Object catch (error) {
      if (!ref.mounted) return;
      _fail(
        RomStudioDefinitionProblem.failed(
          error is EcuStudioPickIncomplete
              ? RomStudioFileFailure.pickIncomplete
              : RomStudioFileFailure.pickerFailed,
        ),
      );
      return;
    }
    if (!ref.mounted) {
      await romStudioDiscardAll(picked);
      return;
    }
    if (picked.isEmpty) {
      state = _copy(busy: false, problem: state.problem);
      return;
    }
    try {
      await _importPicked(picked);
    } finally {
      // Every path, a refusal unread included: the platform's copies go.
      await romStudioDiscardAll(picked);
    }
  }

  Future<void> _importPicked(List<RomStudioPickedFile> picked) async {
    // Every limit the parser enforces is checked on the declared sizes
    // first, so a refused file is not read into memory.
    final names = <String>{..._bytes.keys};
    var total = _bytes.values.fold<int>(0, (sum, item) => sum + item.length);
    for (final file in picked) {
      if (!names.add(romStudioBaseName(file.name))) {
        _fail(
          const RomStudioDefinitionProblem.failed(
            RomStudioFileFailure.duplicateFileName,
          ),
        );
        return;
      }
      final declared = file.length;
      if (declared != null && declared > maxDefinitionFileBytes) {
        _fail(
          RomStudioDefinitionProblem.rejected(
            DefinitionFailure.fileTooLarge,
            file: romStudioBaseName(file.name),
          ),
        );
        return;
      }
      total += declared ?? 0;
    }
    if (names.length > maxDefinitionFiles) {
      _fail(
        const RomStudioDefinitionProblem.rejected(
          DefinitionFailure.tooManyFiles,
        ),
      );
      return;
    }
    if (total > maxDefinitionSetBytes) {
      _fail(
        const RomStudioDefinitionProblem.rejected(
          DefinitionFailure.setTooLarge,
        ),
      );
      return;
    }

    final candidate = <String, Uint8List>{..._bytes};
    // Declared sizes may be unknown or understated, so each read is bounded
    // as well: by the file limit and by what is left of the set limit.
    var held = _bytes.values.fold<int>(0, (sum, item) => sum + item.length);
    try {
      for (final file in picked) {
        final name = romStudioBaseName(file.name);
        final left = maxDefinitionSetBytes - held;
        final limit = left < maxDefinitionFileBytes
            ? left
            : maxDefinitionFileBytes;
        final Uint8List bytes;
        try {
          bytes = await file.read(limit < 0 ? 0 : limit);
        } on EcuStudioReadLimitExceeded {
          if (!ref.mounted) return;
          _fail(
            left < maxDefinitionFileBytes
                ? const RomStudioDefinitionProblem.rejected(
                    DefinitionFailure.setTooLarge,
                  )
                : RomStudioDefinitionProblem.rejected(
                    DefinitionFailure.fileTooLarge,
                    file: name,
                  ),
          );
          return;
        }
        candidate[name] = bytes;
        held += bytes.length;
        if (!ref.mounted) return;
      }
    } on Object {
      if (!ref.mounted) return;
      _fail(
        const RomStudioDefinitionProblem.failed(
          RomStudioFileFailure.readFailed,
        ),
      );
      return;
    }

    final run = ref.read(romStudioBackgroundRunnerProvider);
    final RomStudioDefinitionParse parsed;
    try {
      parsed = await run(_parseTask(candidate));
    } on Object {
      if (!ref.mounted) return;
      _fail(
        const RomStudioDefinitionProblem.failed(
          RomStudioFileFailure.readFailed,
        ),
      );
      return;
    }
    if (!ref.mounted) return;
    final failure = parsed.failure;
    if (failure != null) {
      _fail(
        RomStudioDefinitionProblem.rejected(
          failure.reason,
          file: failure.file,
          subject: failure.subject,
        ),
      );
      return;
    }
    final set = parsed.set!;
    _bytes = candidate;
    _set = set;
    final ids = set.romIds;
    // With several ids the operator chooses; nothing is guessed from a file
    // name. An earlier choice is kept when the id still exists.
    final keep = ids.contains(state.selectedId) ? state.selectedId : null;
    final target = keep ?? (ids.length == 1 ? ids.single : null);
    state = RomStudioDefinitionState(
      busy: target != null,
      files: List.unmodifiable(parsed.files!),
      romIds: ids,
    );
    if (target != null) await _resolve(set, target);
  }

  /// Chooses which definition id to use.
  Future<void> select(String id) async {
    final set = _set;
    if (state.busy || set == null || !state.romIds.contains(id)) return;
    state = RomStudioDefinitionState(
      busy: true,
      files: state.files,
      romIds: state.romIds,
      selectedId: state.selectedId,
      resolved: state.resolved,
    );
    await _resolve(set, id);
  }

  Future<void> _resolve(DefinitionSet set, String id) async {
    final run = ref.read(romStudioBackgroundRunnerProvider);
    RomStudioDefinitionResolve result;
    try {
      result = await run(_resolveTask(set, id));
    } on Object {
      if (!ref.mounted) return;
      _fail(
        const RomStudioDefinitionProblem.failed(
          RomStudioFileFailure.readFailed,
        ),
      );
      return;
    }
    if (!ref.mounted) return;
    final failure = result.failure;
    state = RomStudioDefinitionState(
      files: state.files,
      romIds: state.romIds,
      selectedId: id,
      resolved: result.resolved,
      problem: failure == null
          ? null
          : RomStudioDefinitionProblem.rejected(
              failure.reason,
              file: failure.file,
              subject: failure.subject,
            ),
    );
  }

  /// Forgets every imported definition file.
  void clear() {
    if (state.busy) return;
    _bytes = const {};
    _set = null;
    state = const RomStudioDefinitionState();
  }
}

final romStudioDefinitionProvider =
    NotifierProvider.autoDispose<
      RomStudioDefinitionController,
      RomStudioDefinitionState
    >(RomStudioDefinitionController.new);
