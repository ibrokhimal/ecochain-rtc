import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';

/// Picks one device of a kind; `null` is the platform default.
class DevicePicker extends StatelessWidget {
  const DevicePicker({
    super.key,
    required this.devices,
    required this.selected,
    required this.onChanged,
    required this.label,
    required this.icon,
  });

  /// Devices of one kind, as the platform lists them.
  final List<RtcMediaDevice> devices;

  /// Chosen device id; one that is gone shows the default.
  final String? selected;

  final ValueChanged<String?>? onChanged;

  /// Name of the kind, also for devices without a name: "Camera 2".
  final String label;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final shown = distinctDevices(devices, selected);
    final value = shown.any((d) => d.id == selected) ? selected : null;
    return DropdownButtonFormField<String?>(
      key: ValueKey('device.$label.$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20), isDense: true),
      items: [
        DropdownMenuItem(value: null, child: Text(context.t.join.systemDefault)),
        for (final (i, d) in shown.indexed)
          DropdownMenuItem(
            value: d.id,
            child: Text(d.label.isEmpty ? '$label ${i + 1}' : d.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
