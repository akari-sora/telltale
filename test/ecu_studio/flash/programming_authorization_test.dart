library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';

import 'support/flash_fixtures.dart';

void main() {
  setUpAll(mintFixtureBackups);

  test(
    'only a preflighted attempt can issue once, with its policy lifetime',
    () async {
      final rig = Rig();
      final session = rig.open(rig.flashJob());
      expect(session.authorizationBinding, isNull);
      await session.runPreflight();
      final binding = session.authorizationBinding!;
      expect(binding.operation, EcuStudioOperation.simulatedProgram);
      expect(binding.sessionId, 'session-0001');
      expect(
        binding.targetBinding,
        'e56bf6fbad47e73dc3f6a71cec0aea1f48aba1f41fa50992a4f7561990fd7383',
      );
      expect(binding.connectionGeneration, 7);
      expect(binding.lifecycleEpoch, 3);
      expect(binding.profileRevision, 1);
      final denied = session.issueAuthorization(
        OperatorConsent(binding: binding, granted: false),
      );
      expect(denied.refusal, AuthorizationIssueRefusal.consentDenied);
      final consent = OperatorConsent(binding: binding, granted: true);
      final grant = session.issueAuthorization(consent).authorization!;
      expect(grant.issuedAt, const Duration(seconds: 100));
      expect(grant.expiresAt, const Duration(seconds: 130));
      expect(
        session.issueAuthorization(consent).refusal,
        AuthorizationIssueRefusal.alreadyIssued,
      );
      expect(
        () => jsonEncode(grant),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );
      expect(rig.backend.mutatingCalls, 0);
    },
  );

  test('every fact belongs to the consent reviewed for this attempt', () async {
    final rig = Rig();
    final session = rig.open(rig.flashJob());
    await session.runPreflight();
    final b = session.authorizationBinding!;
    final changes = [
      'session',
      'operation',
      'profile id',
      'revision',
      'profile hash',
      'image',
      'backup',
      'unit',
      'policy',
      'generation',
      'epoch',
    ];
    for (final change in changes) {
      final other = AuthorizationBinding(
        sessionId: change == 'session' ? 'second-0001' : b.sessionId,
        operation: change == 'operation'
            ? EcuStudioOperation.benchProgram
            : b.operation,
        profileId: change == 'profile id' ? 'other_ecu' : b.profileId,
        profileRevision: change == 'revision' ? 2 : b.profileRevision,
        profileHash: change == 'profile hash' ? 'other' : b.profileHash,
        imageSha256: change == 'image' ? null : b.imageSha256,
        backupSha256: change == 'backup' ? null : b.backupSha256,
        targetBinding: change == 'unit' ? 'other' : b.targetBinding,
        requirementsHash: change == 'policy' ? 'other' : b.requirementsHash,
        connectionGeneration: change == 'generation'
            ? 8
            : b.connectionGeneration,
        lifecycleEpoch: change == 'epoch' ? 4 : b.lifecycleEpoch,
      );
      expect(b, isNot(other), reason: change);
      expect(
        session
            .issueAuthorization(OperatorConsent(binding: other, granted: true))
            .refusal,
        AuthorizationIssueRefusal.consentBindingMismatch,
        reason: change,
      );
    }
    final secondRig = Rig();
    final second = secondRig.open(secondRig.flashJob());
    await second.runPreflight();
    final copy = second.authorizationBinding!;
    expect(copy, b);
    expect(
      session
          .issueAuthorization(OperatorConsent(binding: copy, granted: true))
          .authorization,
      isNull,
    );
    final foreign = secondRig.authorize(second);
    expect(
      (await session.confirm(foreign)).verdict,
      AuthorizationVerdict.notIssuedHere,
    );
    expect(rig.backend.mutatingCalls, 0);
  });

  for (final seconds in [99, 130]) {
    test(
      'a clock at $seconds cannot use a grant issued at 100 for 30 seconds',
      () async {
        final rig = Rig();
        final session = rig.open(rig.backupJob());
        await session.runPreflight();
        final grant = rig.authorize(session);
        rig.environment.now = Duration(seconds: seconds);
        expect(
          (await session.confirm(grant)).verdict,
          AuthorizationVerdict.expired,
        );
        expect(rig.backend.mutatingCalls, 0);
      },
    );
  }
}
