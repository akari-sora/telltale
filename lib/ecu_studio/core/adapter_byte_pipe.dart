library;

import 'dart:async';
import 'dart:typed_data';

/// What is known about a write once the call returns.
///
/// The three states exist because "the write threw" is not evidence that no
/// byte left the phone. A caller may retry only after [provenNotWritten].
enum PipeWriteDisposition {
  /// Refused before any byte was handed to the operating system.
  provenNotWritten,

  /// Every byte was accepted by the operating system's transfer call.
  written,

  /// Some bytes may have left. Never retried automatically.
  partialOrUnknown,
}

/// Result of one [AdapterBytePipe.write].
final class PipeWriteResult {
  final PipeWriteDisposition disposition;

  /// Bytes the platform confirmed. Meaningful for [PipeWriteDisposition.written]
  /// and as a lower bound for [PipeWriteDisposition.partialOrUnknown].
  final int bytesAccepted;

  /// Stable machine-readable reason for anything but a clean write.
  final String? reason;

  const PipeWriteResult({
    required this.disposition,
    required this.bytesAccepted,
    this.reason,
  });

  bool get isWritten => disposition == PipeWriteDisposition.written;

  @override
  String toString() =>
      'PipeWriteResult($disposition, accepted: $bytesAccepted'
      '${reason == null ? '' : ', reason: $reason'})';
}

/// Why a pipe stopped being usable.
enum PipeClosureCause {
  /// The owner called [AdapterBytePipe.close].
  closedByOwner,

  /// The adapter was unplugged.
  detached,

  /// The user or the system took the access permission away.
  permissionRevoked,

  /// A read or write failed in a way the pipe cannot recover from.
  ioFailure,
}

/// Terminal event of a pipe. Emitted at most once.
final class PipeClosure {
  final PipeClosureCause cause;
  final String? detail;

  const PipeClosure(this.cause, [this.detail]);

  @override
  String toString() =>
      'PipeClosure($cause${detail == null ? '' : ', $detail'})';
}

/// An exclusive, opened byte channel to one physical adapter.
///
/// This is the whole surface the protocol layer sees of USB (or of a serial
/// node on desktop, or of a test double). It carries bytes and nothing else:
/// no adapter commands, no CAN, no retry.
///
/// Contract:
///  * [incoming] delivers bytes in order with **arbitrary chunk boundaries**.
///    A chunk may hold part of a message or several messages.
///  * The implementation keeps reading from the device whether or not anyone
///    listens. An adapter that is not read drops bus frames silently.
///  * [write] hands the given bytes to the device as **one** logical write.
///    A command line and its binary payload must be passed in a single call;
///    the adapter rejects a payload that arrives late.
///  * After [closed] completes, [write] returns
///    [PipeWriteDisposition.provenNotWritten] and [incoming] is done.
///  * [generation] identifies this opening. A reopened adapter is a different
///    pipe with a different generation, and nothing from the old one may be
///    attributed to it.
abstract interface class AdapterBytePipe {
  /// Identifies this opening of the device.
  int get generation;

  bool get isOpen;

  /// Single-subscription stream of received bytes.
  Stream<Uint8List> get incoming;

  /// Completes exactly once, when the pipe can no longer be used.
  Future<PipeClosure> get closed;

  /// Writes [bytes] as one logical write, waiting at most [timeout].
  Future<PipeWriteResult> write(Uint8List bytes, {required Duration timeout});

  /// Releases the device. Idempotent.
  Future<void> close();
}
