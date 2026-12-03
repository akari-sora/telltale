library;

import 'dart:convert';

import '../core/address_interval.dart';
import '../core/content_hash.dart';
import '../identity/ecu_profile.dart';
import '../rom/image/rom_checksum.dart';

// Facts a programming preflight needs that the profile schema (v1) does not
// carry yet. They are supplied by the caller next to the profile and bound
// to that profile's id, revision and canonical hash, so a requirements
// value written for one profile revision cannot be applied to another.
//
// Nothing here has a default. A missing value is a preflight blocker, never
// a guessed number: GitLab #142 states that a 12 V static threshold or an
// approximate 13.5 V reference is not universally safe.

/// The supply range one exact profile declares for programming.
final class SupplyVoltageRange {
  final int minMillivolts;
  final int maxMillivolts;

  SupplyVoltageRange({
    required this.minMillivolts,
    required this.maxMillivolts,
  }) {
    if (minMillivolts <= 0 || maxMillivolts < minMillivolts) {
      throw ArgumentError.value(
        '$minMillivolts..$maxMillivolts',
        'range',
        'Needs 0 < min <= max.',
      );
    }
  }

  bool contains(int millivolts) =>
      millivolts >= minMillivolts && millivolts <= maxMillivolts;
}

/// One adapter model and firmware build.
final class AdapterDescriptor {
  final String model;
  final String firmware;

  const AdapterDescriptor({required this.model, required this.firmware});

  bool get identified => model.trim().isNotEmpty && firmware.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is AdapterDescriptor &&
      model == other.model &&
      firmware == other.firmware;

  @override
  int get hashCode => Object.hash(model, firmware);

  @override
  String toString() => 'AdapterDescriptor($model, $firmware)';
}

/// The interruption cases GitLab #144 requires a recovery plan to keep
/// apart.
enum InterruptionClass {
  provenNotSent('proven_not_sent'),
  potentiallyAccepted('potentially_accepted'),
  programmingInProgress('programming_in_progress'),
  unknownOutcome('unknown_outcome'),
  completedNotVerified('completed_not_verified'),
  verifiedNonresponsive('verified_nonresponsive');

  const InterruptionClass(this.stableId);

  final String stableId;
}

/// A recovery procedure that was demonstrated for this exact profile.
///
/// The id is opaque: it names a reviewed document outside this code. No
/// procedure text or step lives here.
final class ValidatedRecoveryRecipe {
  static final RegExp _idPattern = RegExp(r'^[a-z0-9_]{1,64}$');

  final String recipeId;
  final Set<InterruptionClass> validatedFor;

  ValidatedRecoveryRecipe({
    required this.recipeId,
    required Iterable<InterruptionClass> validatedFor,
  }) : validatedFor = Set.unmodifiable(validatedFor) {
    if (!_idPattern.hasMatch(recipeId)) {
      throw ArgumentError.value(recipeId, 'recipeId', 'Not a recipe id.');
    }
    if (this.validatedFor.isEmpty) {
      throw ArgumentError.value(
        recipeId,
        'validatedFor',
        'A recipe validated for nothing is not a recipe.',
      );
    }
  }
}

/// What one exact profile revision requires before and during programming.
///
/// Fields that belong in a later profile schema revision; see the packet
/// report. Bounds on the block lengths keep every loop over a region
/// finite.
final class ProgrammingProfileRequirements {
  /// Largest block length accepted, in bytes.
  static const int maxBlockLength = 4096;

  /// Most regions accepted in either list.
  static const int maxRegions = 64;

  final String profileId;
  final int profileRevision;
  final String profileCanonicalHash;

  /// Null means the profile declares no range. That blocks; it never falls
  /// back to a number.
  final SupplyVoltageRange? supplyRange;

  /// How old a supply reading may be when it is used.
  final Duration supplyFreshnessBudget;

  /// How old a vehicle-stationary observation may be when it is used.
  final Duration stationaryFreshnessBudget;

  /// How long an authorization may wait before its first dispatch.
  final Duration authorizationValidity;

  /// Free storage needed for the journal and the readback.
  final int requiredFreeStorageBytes;

  /// Exact adapter builds this profile was qualified with. Empty allows
  /// none.
  final List<AdapterDescriptor> allowedAdapters;

  /// Regions a readback may ask for.
  final List<AddressInterval> readableRegions;

  /// Regions that may be erased and written. Each must lie inside one
  /// non-protected region of the profile geometry.
  final List<AddressInterval> programmableRegions;

  final int readBlockLength;
  final int writeBlockLength;

  /// Where the image's checksum table is. Null means not declared, which
  /// blocks programming: an unchecked image is not written.
  final ChecksumTableLayout? checksumLayout;

  /// Empty means no recovery was demonstrated for this profile.
  final List<ValidatedRecoveryRecipe> validatedRecoveryRecipes;

  ProgrammingProfileRequirements({
    required this.profileId,
    required this.profileRevision,
    required this.profileCanonicalHash,
    required this.supplyRange,
    required this.supplyFreshnessBudget,
    required this.stationaryFreshnessBudget,
    required this.authorizationValidity,
    required this.requiredFreeStorageBytes,
    required Iterable<AdapterDescriptor> allowedAdapters,
    required Iterable<AddressInterval> readableRegions,
    required Iterable<AddressInterval> programmableRegions,
    required this.readBlockLength,
    required this.writeBlockLength,
    required this.checksumLayout,
    required Iterable<ValidatedRecoveryRecipe> validatedRecoveryRecipes,
  }) : allowedAdapters = List.unmodifiable(allowedAdapters),
       readableRegions = List.unmodifiable(readableRegions),
       programmableRegions = List.unmodifiable(programmableRegions),
       validatedRecoveryRecipes = List.unmodifiable(validatedRecoveryRecipes) {
    void positive(Duration value, String name) {
      if (value <= Duration.zero) {
        throw ArgumentError.value(value, name, 'Must be positive.');
      }
    }

    void block(int value, String name) {
      if (value < 1 || value > maxBlockLength) {
        throw ArgumentError.value(value, name, 'Must be 1..$maxBlockLength.');
      }
    }

    positive(supplyFreshnessBudget, 'supplyFreshnessBudget');
    positive(stationaryFreshnessBudget, 'stationaryFreshnessBudget');
    positive(authorizationValidity, 'authorizationValidity');
    block(readBlockLength, 'readBlockLength');
    block(writeBlockLength, 'writeBlockLength');
    if (requiredFreeStorageBytes <= 0) {
      throw ArgumentError.value(
        requiredFreeStorageBytes,
        'requiredFreeStorageBytes',
        'Must be positive.',
      );
    }
    if (this.allowedAdapters.any((adapter) => !adapter.identified)) {
      throw ArgumentError.value(
        allowedAdapters,
        'allowedAdapters',
        'Missing build identity.',
      );
    }
    if (this.readableRegions.length > maxRegions ||
        this.programmableRegions.length > maxRegions) {
      throw ArgumentError.value(maxRegions, 'regions', 'Too many regions.');
    }
  }

  /// Versioned JSON tuple. Region order affects dispatch and is signed.
  /// Interruption classes are a set and are sorted by stable identifier.
  late final String digest = sha256Hex(
    utf8.encode(
      jsonEncode([
        'programming_requirements_v1',
        profileId,
        profileRevision,
        profileCanonicalHash,
        if (supplyRange case final range?)
          [range.minMillivolts, range.maxMillivolts]
        else
          null,
        supplyFreshnessBudget.inMicroseconds,
        stationaryFreshnessBudget.inMicroseconds,
        authorizationValidity.inMicroseconds,
        requiredFreeStorageBytes,
        [
          for (final a in allowedAdapters) [a.model, a.firmware],
        ],
        [
          for (final r in readableRegions) [r.start, r.length],
        ],
        [
          for (final r in programmableRegions) [r.start, r.length],
        ],
        readBlockLength,
        writeBlockLength,
        if (checksumLayout case final layout?)
          [
            layout.tableAddress,
            layout.entryCount,
            switch (layout.convention) {
              RomRaiderChecksumConvention(:final ramOffset) => [
                'romraider',
                ramOffset,
              ],
              FastEcuChecksumConvention(:final offset) => ['fastecu', offset],
              TuneforgeChecksumConvention() => ['tuneforge'],
            },
          ]
        else
          null,
        [
          for (final recipe in validatedRecoveryRecipes)
            [
              recipe.recipeId,
              recipe.validatedFor.map((c) => c.stableId).toList()..sort(),
            ],
        ],
      ]),
    ),
  );

  /// Whether this value was written for exactly [profile].
  bool bindsTo(EcuProfile profile) =>
      profileId == profile.profileId &&
      profileRevision == profile.revision &&
      profileCanonicalHash == profile.canonicalHash;

  /// Recipe ids demonstrated for [interruption]. Empty when there is none.
  List<String> recipesFor(InterruptionClass interruption) => List.unmodifiable([
    for (final recipe in validatedRecoveryRecipes)
      if (recipe.validatedFor.contains(interruption)) recipe.recipeId,
  ]);
}
