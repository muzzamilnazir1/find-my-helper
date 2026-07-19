import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../services/services.dart';

class BookingScreen extends ConsumerStatefulWidget {
  final String helperId;
  const BookingScreen({super.key, required this.helperId});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _descCtrl    = TextEditingController();
  final _addressCtrl = TextEditingController();
  DateTime? _scheduledAt;
  bool _loading = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(hours: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;

    setState(() {
      _scheduledAt = DateTime(
          date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_scheduledAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a date and time')));
      return;
    }

    setState(() => _loading = true);

    final user   = ref.read(currentUserModelProvider).valueOrNull;
    final helper = await ref.read(firestoreServiceProvider).getHelper(widget.helperId);

    if (user == null || helper == null) {
      setState(() => _loading = false);
      return;
    }

    // User ki location Firestore se nikalo (booking mein save karne ke liye)
    GeoPoint? userLoc;
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      userLoc = userDoc.data()?['location'] as GeoPoint?;
    } catch (_) {}

    final booking = BookingModel(
      id:              '',
      userId:          user.uid,
      userName:        user.name,
      helperId:        helper.uid,
      helperName:      helper.name,
      helperCategory:  helper.category,
      helperPhotoUrl:  helper.photoUrl,
      description:     _descCtrl.text.trim(),
      scheduledAt:     _scheduledAt!,
      status:          BookingStatus.pending,
      address:         _addressCtrl.text.trim(),
      userLocation:    userLoc,
      createdAt:       DateTime.now(),
    );

    try {
      final id = await ref.read(firestoreServiceProvider).createBooking(booking);
      if (!mounted) return;
      context.go('/bookings');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking sent! Waiting for helper to accept.'),
          backgroundColor: AppColors.success,
        ));
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to create booking.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final helperAsync = ref.watch(helperDetailProvider(widget.helperId));

    return Scaffold(
      appBar: AppBar(title: const Text('Book Helper')),
      body: helperAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (helper) {
          if (helper == null) return const Center(child: Text('Not found'));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Helper summary
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.userTint,
                          backgroundImage: helper.photoUrl != null
                              ? NetworkImage(helper.photoUrl!) : null,
                          child: helper.photoUrl == null
                              ? Text(helper.name[0],
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700))
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(helper.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                            Text(helper.category,
                              style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 13)),
                          ],
                        ),
                        const Spacer(),
                        Text('Rs ${helper.ratePerHour.toStringAsFixed(0)}/hr',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          )),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Describe the job
                  const Text('Describe the Job',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 4,
                    maxLength: 300,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Leaking kitchen pipe under the sink, needs fixing urgently.',
                    ),
                    validator: (v) => (v == null || v.trim().length < 10)
                        ? 'Please describe the job (min 10 chars)' : null,
                  ),

                  const SizedBox(height: 16),

                  // Address
                  const Text('Your Address',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _addressCtrl,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.location_on_outlined),
                      hintText: 'House 12, Street 4, DHA Lahore',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter your address' : null,
                  ),

                  const SizedBox(height: 16),

                  // Date & Time
                  const Text('Schedule',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickDateTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).inputDecorationTheme.fillColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              color: AppColors.textSecondary),
                          const SizedBox(width: 12),
                          Text(
                            _scheduledAt == null
                                ? 'Select date & time'
                                : '${_scheduledAt!.day}/${_scheduledAt!.month}/${_scheduledAt!.year}  '
                                  '${_scheduledAt!.hour.toString().padLeft(2, '0')}:'
                                  '${_scheduledAt!.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              color: _scheduledAt == null
                                  ? AppColors.textHint
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _confirm,
                      child: _loading
                          ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Confirm Booking'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
