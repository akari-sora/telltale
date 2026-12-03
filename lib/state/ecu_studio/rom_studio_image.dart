/// The opened ROM file, its optional backup manifest and the ECU profile the
/// operator states it is for.
///
/// Nothing here is persisted: the provider is auto-disposed with the screen
/// and the bytes live only in this state.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/identity/ecu_profile.dart';
import '../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../ecu_studio/rom/image/rom_backup_manifest.dart';
import '../../ecu_studio/rom/image/rom_image.dart';
import '../../ecu_studio/rom/workspace/rom_workspace.dart';
import 'rom_studio_seams.dart';

/// Why the last attempt to open a ROM file produced no image.
final class RomStudioImageProblem {
  const RomStudioImageProblem.rejected(RomImageRejection this.rejection)
    : failure = null;
  const RomStudioImageProblem.failed(RomStudioFileFailure this.failure)
    : rejection = null;

  final RomImageRejection? rejection;
  final RomStudioFileFailure? failure;
}

/// Why the last attempt to open a manifest produced none.
final class RomStudioManifestProblem {
  const RomStudioManifestProblem.rejected(
    RomManifestRejection this.rejection,
    this.field,
  ) : failure = null;
  const RomStudioManifestProblem.failed(RomStudioFileFailure this.failure)
    : rejection = null,
      field = null;

  final RomManifestRejection? rejection;

  /// Schema key the rejection names, such as `coverage[2].kind`.
  final String? field;
  final RomStudioFileFailure? failure;
}

final class RomStudioImageState {
  const RomStudioImageState({
    this.busy = false,
    this.image,
    this.fileName,
    this.sourceId,
    this.imageProblem,
    this.manifest,
    this.manifestFileName,
    this.manifestRecordsEcuReadback = false,
    this.manifestProblem,
    this.profile,
    this.profileRegistry,
    this.sourceExport,
  });

  final bool busy;
  final RomImage? image;

  /// Base name of the opened file.
  final String? fileName;

  /// Opaque origin of the opened file; compared with export targets only.
  final String? sourceId;
  final RomStudioImageProblem? imageProblem;

  /// A manifest that parsed. Whether it describes [image] is the workspace's
  /// verdict, not this state's.
  final RomBackupManifest? manifest;
  final String? manifestFileName;

  /// The saved record says `ecu_readback`. The parsed [manifest] reports an
  /// import origin for it, because nothing in a file shows that the bytes
  /// came from an ECU; this keeps the record's own claim so the screen can
  /// state both without calling either one the recorded origin wrongly.
  final bool manifestRecordsEcuReadback;
  final RomStudioManifestProblem? manifestProblem;

  /// The operator's statement of which ECU the file is for.
  final EcuProfile? profile;

  /// The registry [profile] was chosen from. The offline-edit rule judges the
  /// profile against this registry.
  final EcuProfileRegistry? profileRegistry;

  /// The export this session issued for [image], set only when the operator
  /// continues from it. The workspace ties a later export to this edit only
  /// through this exact record; the same bytes and manifest read back from
  /// files carry no such tie, so every file pick clears it.
  final RomExported? sourceExport;
}

final class RomStudioImageController extends Notifier<RomStudioImageState> {
  @override
  RomStudioImageState build() => const RomStudioImageState();

  RomStudioImageState _with({
    bool? busy,
    RomStudioImageProblem? imageProblem,
    RomStudioManifestProblem? manifestProblem,
  }) => RomStudioImageState(
    busy: busy ?? state.busy,
    image: state.image,
    fileName: state.fileName,
    sourceId: state.sourceId,
    imageProblem: imageProblem,
    manifest: state.manifest,
    manifestFileName: state.manifestFileName,
    manifestRecordsEcuReadback: state.manifestRecordsEcuReadback,
    manifestProblem: manifestProblem,
    profile: state.profile,
    profileRegistry: state.profileRegistry,
    sourceExport: state.sourceExport,
  );

  /// Asks for a ROM file and opens it. A file that is refused leaves the
  /// previously opened one in place.
  Future<void> openImage() async {
    if (state.busy) return;
    state = _with(busy: true, manifestProblem: state.manifestProblem);
    final RomStudioPickedFile? picked;
    try {
      picked = await ref
          .read(romStudioFilePickerProvider)
          .pickOne(RomStudioPickKind.romImage);
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = _with(
        busy: false,
        imageProblem: RomStudioImageProblem.failed(
          error is EcuStudioPickIncomplete
              ? RomStudioFileFailure.pickIncomplete
              : RomStudioFileFailure.pickerFailed,
        ),
        manifestProblem: state.manifestProblem,
      );
      return;
    }
    if (!ref.mounted) {
      await romStudioDiscardAll([?picked]);
      return;
    }
    if (picked == null) {
      state = _with(
        busy: false,
        imageProblem: state.imageProblem,
        manifestProblem: state.manifestProblem,
      );
      return;
    }
    try {
      // The size is checked before the read so an oversized file is never
      // pulled into memory.
      final declared = picked.length;
      if (declared != null && declared > RomImage.maxLength) {
        state = _with(
          busy: false,
          imageProblem: const RomStudioImageProblem.rejected(
            RomImageRejection.oversize,
          ),
          manifestProblem: state.manifestProblem,
        );
        return;
      }
      final RomImage image;
      try {
        // The read is bounded too: a size the platform understates or does
        // not know must not let a larger file into memory.
        final bytes = await picked.read(RomImage.maxLength);
        // Fewer or more bytes than stated is a cut-off read or a file that
        // changed while it was read, not a ROM of another size.
        if (declared != null && bytes.length != declared) {
          if (!ref.mounted) return;
          state = _with(
            busy: false,
            imageProblem: const RomStudioImageProblem.failed(
              RomStudioFileFailure.lengthMismatch,
            ),
            manifestProblem: state.manifestProblem,
          );
          return;
        }
        image = RomImage.fromBytes(bytes);
      } on EcuStudioReadLimitExceeded {
        if (!ref.mounted) return;
        state = _with(
          busy: false,
          imageProblem: const RomStudioImageProblem.rejected(
            RomImageRejection.oversize,
          ),
          manifestProblem: state.manifestProblem,
        );
        return;
      } on RomImageRejected catch (rejected) {
        if (!ref.mounted) return;
        state = _with(
          busy: false,
          imageProblem: RomStudioImageProblem.rejected(rejected.reason),
          manifestProblem: state.manifestProblem,
        );
        return;
      } on Object {
        if (!ref.mounted) return;
        state = _with(
          busy: false,
          imageProblem: const RomStudioImageProblem.failed(
            RomStudioFileFailure.readFailed,
          ),
          manifestProblem: state.manifestProblem,
        );
        return;
      }
      if (!ref.mounted) return;
      // A new file starts clean: the manifest and the profile statement were
      // made about the previous file.
      state = RomStudioImageState(
        image: image,
        fileName: romStudioBaseName(picked.name),
        sourceId: picked.sourceId,
      );
    } finally {
      // Every path, a refusal unread included: the platform's copy goes.
      await romStudioDiscardAll([picked]);
    }
  }

  /// Asks for a backup manifest written by this app for the opened image.
  Future<void> openManifest() async {
    if (state.busy || state.image == null) return;
    state = _with(busy: true, imageProblem: state.imageProblem);
    final RomStudioPickedFile? picked;
    try {
      picked = await ref
          .read(romStudioFilePickerProvider)
          .pickOne(RomStudioPickKind.manifest);
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = _with(
        busy: false,
        imageProblem: state.imageProblem,
        manifestProblem: RomStudioManifestProblem.failed(
          error is EcuStudioPickIncomplete
              ? RomStudioFileFailure.pickIncomplete
              : RomStudioFileFailure.pickerFailed,
        ),
      );
      return;
    }
    if (!ref.mounted) {
      await romStudioDiscardAll([?picked]);
      return;
    }
    if (picked == null) {
      state = _with(
        busy: false,
        imageProblem: state.imageProblem,
        manifestProblem: state.manifestProblem,
      );
      return;
    }
    RomStudioManifestProblem? problem;
    RomBackupManifest? manifest;
    final declared = picked.length;
    try {
      if (declared != null && declared > RomBackupManifest.maxJsonLength) {
        problem = const RomStudioManifestProblem.rejected(
          RomManifestRejection.inputTooLarge,
          null,
        );
      } else {
        try {
          final bytes = await picked.read(RomBackupManifest.maxJsonLength);
          // A saved `ecu_readback` record parses with an import origin: only
          // a read made by this app could show where the bytes came from.
          manifest = RomBackupManifest.parse(utf8.decode(bytes));
        } on EcuStudioReadLimitExceeded {
          problem = const RomStudioManifestProblem.rejected(
            RomManifestRejection.inputTooLarge,
            null,
          );
        } on RomManifestRejected catch (rejected) {
          problem = RomStudioManifestProblem.rejected(
            rejected.reason,
            rejected.field,
          );
        } on FormatException {
          // Not UTF-8, so it cannot be the JSON this app writes.
          problem = const RomStudioManifestProblem.rejected(
            RomManifestRejection.notJson,
            null,
          );
        } on Object {
          problem = const RomStudioManifestProblem.failed(
            RomStudioFileFailure.readFailed,
          );
        }
      }
    } finally {
      // Every path, a refusal unread included: the platform's copy goes.
      await romStudioDiscardAll([picked]);
    }
    if (!ref.mounted) return;
    if (manifest == null) {
      state = _with(
        busy: false,
        imageProblem: state.imageProblem,
        manifestProblem: problem,
      );
      return;
    }
    // No sourceExport: a manifest read from a file is not the record this
    // session issued, even when its text is identical.
    state = RomStudioImageState(
      image: state.image,
      fileName: state.fileName,
      sourceId: state.sourceId,
      imageProblem: state.imageProblem,
      manifest: manifest,
      manifestFileName: romStudioBaseName(picked.name),
      manifestRecordsEcuReadback:
          manifest.toJson()['origin'] == RomImageOrigin.ecuReadback.stableId,
      profile: state.profile,
      profileRegistry: state.profileRegistry,
    );
  }

  /// Drops the manifest, and with it any continued export record; the image
  /// is then treated as an imported file again.
  void removeManifest() {
    if (state.busy) return;
    state = RomStudioImageState(
      image: state.image,
      fileName: state.fileName,
      sourceId: state.sourceId,
      imageProblem: state.imageProblem,
      profile: state.profile,
      profileRegistry: state.profileRegistry,
    );
  }

  /// Records the operator's statement that the file is for [profile], one
  /// of [registry]'s profiles. Null withdraws it.
  void chooseProfile(EcuProfile? profile, {EcuProfileRegistry? registry}) {
    if (state.busy || state.image == null) return;
    state = RomStudioImageState(
      image: state.image,
      fileName: state.fileName,
      sourceId: state.sourceId,
      imageProblem: state.imageProblem,
      manifest: state.manifest,
      manifestFileName: state.manifestFileName,
      manifestRecordsEcuReadback: state.manifestRecordsEcuReadback,
      manifestProblem: state.manifestProblem,
      profile: profile,
      profileRegistry: profile == null ? null : registry,
      sourceExport: state.sourceExport,
    );
  }

  /// Opens [exported], an export this session issued and saved, in place of
  /// the current file, together with its issued manifest and record. The
  /// profile statement stays: the export is the stated file with table edits.
  ///
  /// [fileName] and [manifestFileName] name the saved files, for display
  /// and for the next export's file name only.
  void continueFromExport(
    RomExported exported, {
    required String fileName,
    required String manifestFileName,
  }) {
    if (state.busy || state.image == null) return;
    state = RomStudioImageState(
      image: exported.image,
      fileName: romStudioBaseName(fileName),
      // The saved files are in the export folder under new names, and the
      // sink never replaces a file, so no target can equal them.
      sourceId: null,
      manifest: exported.manifest,
      manifestFileName: romStudioBaseName(manifestFileName),
      profile: state.profile,
      profileRegistry: state.profileRegistry,
      sourceExport: exported,
    );
  }
}

final romStudioImageProvider =
    NotifierProvider.autoDispose<RomStudioImageController, RomStudioImageState>(
      RomStudioImageController.new,
    );
