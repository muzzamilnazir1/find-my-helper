import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../services/services.dart';

class AvailabilityScreen extends ConsumerStatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  ConsumerState<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends ConsumerState<AvailabilityScreen> {
  HelperStatus _status = HelperStatus.unavailable;
  double _radius       = 5.0;
  bool _saving         = false;

  // Work hours (simple toggle per day)
  final Map<String, bool> _workDays = {
    'Mon': true, 'Tue': true, 'Wed': true,
    'Thu': true, 'Fri': true, 'Sat': false, 'Sun': false,
  };
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime   = const TimeOfDay(hour: 18, minute: 0);

  Future<void> _save() async {
    setState(() => _saving = true);
    final uid = ref.read(authStateProvider).valueOrNull?.uid;
    if (uid != null) {
      await ref.read(firestoreServiceProvider)
          .updateHelperStatus(uid, _status);
    }
    setState(() => _saving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Availability saved'),
          backgroundColor: AppColors.success,
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Availability')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Status toggle ──────────────────────────────────────────────
          const Text('Current Status',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: HelperStatus.values.map((s) {
              final colors = {
                HelperStatus.available:   AppColors.available,
                HelperStatus.unavailable: AppColors.unavailable,
                HelperStatus.busy:        AppColors.busy,
              };
              final labels = {
                HelperStatus.available:   'Available',
                HelperStatus.unavailable: 'Offline',
                HelperStatus.busy:        'Busy',
              };
              final selected = _status == s;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _status = s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: selected
                          ? colors[s]!.withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? colors[s]! : AppColors.lightBorder,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 12, height: 12,
                          decoration: BoxDecoration(
                            color: colors[s],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(labels[s]!,
                          style: TextStyle(
                            color: selected ? colors[s] : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          )),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 28),

          // ── Service radius ─────────────────────────────────────────────
          Row(
            children: [
              const Text('Service Radius',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('${_radius.round()} km',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                )),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Jobs within this distance will be shown to you.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Slider(
            value: _radius,
            min: 1, max: 30,
            divisions: 29,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _radius = v),
          ),

          const SizedBox(height: 28),

          // ── Work days ─────────────────────────────────────────────────
          const Text('Working Days',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: _workDays.entries.map((e) {
              return GestureDetector(
                onTap: () => setState(() => _workDays[e.key] = !e.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: e.value
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: e.value
                          ? AppColors.primary
                          : AppColors.lightBorder),
                  ),
                  child: Text(e.key,
                    style: TextStyle(
                      color: e.value
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    )),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 28),

          // ── Work hours ────────────────────────────────────────────────
          const Text('Working Hours',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _TimePicker(
                label: 'Start Time',
                time: _startTime,
                onChanged: (t) => setState(() => _startTime = t),
              )),
              const SizedBox(width: 12),
              Expanded(child: _TimePicker(
                label: 'End Time',
                time: _endTime,
                onChanged: (t) => setState(() => _endTime = t),
              )),
            ],
          ),

          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Save Availability'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimePicker extends StatelessWidget {
  final String label;
  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onChanged;

  const _TimePicker({
    required this.label,
    required this.time,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: time,
        );
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).inputDecorationTheme.fillColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
              style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.access_time,
                    color: AppColors.primary, size: 18),
                const SizedBox(width: 6),
                Text(time.format(context),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 15)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
