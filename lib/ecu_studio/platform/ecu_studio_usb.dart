library;

import '../core/adapter_byte_pipe.dart';
import 'openport_usb_platform.dart';

typedef EcuStudioUsb = ({
  Future<UsbCandidateList> Function() listCandidates,
  Future<UsbPermissionResult> Function(UsbCandidate) requestPermission,
  Future<AdapterBytePipe> Function(UsbCandidate) open,
});

/// Provenance comes from the opened transport, never the peer's reply.
abstract interface class SimulatedAdapterPipe implements AdapterBytePipe {
  static const candidate = UsbCandidate(
    deviceName: 'Simulated OpenPort (network)',
    vendorId: 0,
    productId: 0,
    verdict: UsbCandidateVerdict.openPort,
  );
}
