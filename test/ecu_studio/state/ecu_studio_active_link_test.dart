library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';

import '../identity/support/scripted_diagnostic_link.dart';

EcuStudioActiveLink active(int generation, {int? stamp}) => EcuStudioActiveLink(
  link: ScriptedDiagnosticLink(generation: generation),
  connectionGeneration: stamp ?? generation,
  ownership: const DiagnosticOwnership(mode: DiagnosticOwnershipMode.oneShot),
  origin: IdentityOrigin.liveVehicle,
);

void main() {
  test('retired and superseded generations cannot become current again', () {
    final container = ProviderContainer.test();
    final links = container.read(ecuStudioActiveLinkProvider.notifier);
    final first = active(1);
    final second = active(2);
    links.publish(first);
    links.publish(second);
    expect(() => links.publish(first), throwsStateError);
    links.retire(1);
    expect(container.read(ecuStudioActiveLinkProvider), same(second));
    links.retire(2);
    expect(() => links.publish(second), throwsStateError);
    expect(container.read(ecuStudioActiveLinkProvider), isNull);
    links.retire(4); // Teardown can beat publication.
    expect(() => links.publish(active(3)), throwsStateError);
    expect(() => links.publish(active(4)), throwsStateError);
    links.publish(active(5));
    expect(
      container.read(ecuStudioActiveLinkProvider)?.connectionGeneration,
      5,
    );
  });

  test('a mismatched stamp cannot replace a current link', () {
    final container = ProviderContainer.test();
    final links = container.read(ecuStudioActiveLinkProvider.notifier);
    final first = active(1);
    links.publish(first);
    expect(() => links.publish(active(2, stamp: 3)), throwsArgumentError);
    expect(container.read(ecuStudioActiveLinkProvider), same(first));
    links.publish(active(2));
    expect(
      container.read(ecuStudioActiveLinkProvider)?.connectionGeneration,
      2,
    );
  });
}
