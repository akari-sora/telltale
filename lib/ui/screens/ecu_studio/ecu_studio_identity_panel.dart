import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ecu_studio/identity/ecu_identity_reader.dart';
import '../../../ecu_studio/identity/mode09_codec.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../state/ecu_studio/ecu_studio_identity.dart';
import '../../widgets/panel.dart';
import 'ecu_studio_copy.dart';

class EcuStudioIdentityPanel extends ConsumerStatefulWidget {
  const EcuStudioIdentityPanel({
    required this.identity,
    required this.channelOpen,
    super.key,
  });
  final EcuStudioIdentityState identity;
  final bool channelOpen;
  @override
  ConsumerState<EcuStudioIdentityPanel> createState() => _IdentityPanelState();
}

class _IdentityPanelState extends ConsumerState<EcuStudioIdentityPanel> {
  bool _reveal = false;

  @override
  void didUpdateWidget(EcuStudioIdentityPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.identity.snapshot, widget.identity.snapshot)) {
      _reveal = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = widget.identity;
    final snapshot = state.snapshot;
    final vins =
        snapshot?.responders
            .map((r) => r.vin.value)
            .whereType<String>()
            .toSet() ??
        <String>{};
    String protect(String text) {
      if (!_reveal) {
        for (final vin in vins) {
          final masked = vin.length < 8
              ? '•••'
              : '${vin.substring(0, 3)}••••••••••${vin.substring(vin.length - 4)}';
          text = text.replaceAll(vin, masked);
        }
      }
      return text;
    }

    return Panel(
      key: const Key('ecu_studio_identity'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l.ecuStudioHubIdentity),
          if (state.failure case final reason?)
            Text(studioIdentityFailureText(l, reason)),
          if (snapshot == null && state.failure == null)
            Text(
              state.reading
                  ? l.ecuStudioHubReadingIdentity
                  : l.ecuStudioHubNotRead,
            ),
          if (snapshot != null) ...[
            if (studioOriginText(l, snapshot.origin) case final origin?)
              Text(origin),
            if (!snapshot.isComplete)
              Text(switch (snapshot.interruption) {
                IdentityReadInterruption.temporarilyRefused =>
                  l.ecuStudioHubTemporarilyRefused,
                IdentityReadInterruption.noSupportBitmap =>
                  l.ecuStudioHubSupportUnknown,
                IdentityReadInterruption.uncertainReply =>
                  l.ecuStudioHubUncertainReply,
                _ => l.ecuStudioHubInterrupted,
              }),
            // An unplaced reply leaves no VIN verdict to state: the text
            // above says no VIN is confirmed (r11 row 1).
            if (snapshot.interruption !=
                IdentityReadInterruption.uncertainReply)
              Text(studioVinText(l, snapshot.vinVerdict)),
            if (snapshot.responders.any(
              (r) =>
                  r.vin.isOk || r.vin.status == IdentityFieldStatus.malformed,
            ))
              SwitchListTile(
                key: const Key('ecu_reveal_vin'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _reveal ? l.ecuStudioHubHideVin : l.ecuStudioHubShowVin,
                ),
                value: _reveal,
                onChanged: (value) => setState(() => _reveal = value),
              ),
            for (final responder in snapshot.responders)
              _Responder(
                responder: responder,
                readStates: snapshot.readStates,
                protect: protect,
                reveal: _reveal,
              ),
          ],
          const SizedBox(height: Spacing.sm),
          OutlinedButton(
            key: const Key('ecu_read_identity'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: widget.channelOpen && !state.reading
                ? ref.read(ecuStudioIdentityProvider.notifier).read
                : null,
            child: Text(l.ecuStudioHubReadIdentity),
          ),
        ],
      ),
    );
  }
}

class _Responder extends StatelessWidget {
  const _Responder({
    required this.responder,
    required this.readStates,
    required this.protect,
    required this.reveal,
  });
  final ResponderIdentity responder;
  final Map<Mode09InfoType, InfoTypeReadState> readStates;
  final String Function(String) protect;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = responder;
    Widget field(
      String name,
      Mode09InfoType type,
      IdentityField<Object> data,
      List<String> values, {
      bool private = false,
    }) {
      // A field nobody asked for, or the read never reached, has no value
      // to report: saying "no value reported" would claim it was asked.
      final unasked = data.status == IdentityFieldStatus.absent
          ? switch (readStates[type]) {
              InfoTypeReadState.notRequestedUnsupported ||
              InfoTypeReadState.notRequestedSupportUnknown =>
                l.ecuStudioHubFieldNotRequested,
              InfoTypeReadState.notRead => l.ecuStudioHubFieldNotRead,
              _ => null,
            }
          : null;
      return Padding(
        padding: const EdgeInsets.only(top: Spacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: context.texts.titleSmall),
            Text(unasked ?? studioFieldText(l, data.status)),
            for (final value in values) Text(protect(value)),
            if (data.status == IdentityFieldStatus.malformed &&
                (!private || reveal))
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                minTileHeight: 48,
                title: Text(l.ecuStudioHubRaw(name)),
                children: [
                  Text(
                    data.rawBytes.isEmpty
                        ? l.ecuStudioHubNoRaw
                        : Mode09Codec.hexOf(data.rawBytes),
                  ),
                ],
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.ecuStudioHubResponder(
              r.sourceAddress?.value ?? l.connectionLayerUnknown,
            ),
            style: context.texts.titleMedium,
          ),
          field(
            l.ecuStudioHubVin,
            Mode09InfoType.vin,
            r.vin,
            [?r.vin.value],
            private: true,
          ),
          field(
            l.ecuStudioHubCal,
            Mode09InfoType.calibrationIds,
            r.calibrationIds,
            [
              for (final id
                  in r.calibrationIds.value ?? const <CalibrationId>[])
                id.display ?? Mode09Codec.hexOf(id.rawBytes),
            ],
          ),
          field(
            l.ecuStudioHubCvns,
            Mode09InfoType.cvns,
            r.cvns,
            r.cvns.value ?? const [],
          ),
          field(l.ecuStudioHubName, Mode09InfoType.ecuName, r.ecuName, [
            if (r.ecuName.value case final name?) name.display,
          ]),
        ],
      ),
    );
  }
}
