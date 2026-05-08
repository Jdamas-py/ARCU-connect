import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/push_notification_service.dart';
import '../services/cor_schedule_service.dart';

class ModeratorEventsPage extends StatefulWidget {
  final String clubId;
  final String clubName;

  const ModeratorEventsPage({
    super.key,
    required this.clubId,
    this.clubName = '',
  });

  @override
  State<ModeratorEventsPage> createState() => _ModeratorEventsPageState();
}

class _ModeratorEventsPageState extends State<ModeratorEventsPage> {
  void _showCreateDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    DateTime? selectedDate;
    TimeOfDay? startTime;
    TimeOfDay? endTime;
    List<MemberAvailability>? availabilityResult;
    bool checkingAvailability = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> checkAvailability() async {
            if (selectedDate == null || startTime == null || endTime == null) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(
                    content: Text('Please pick a date, start time, and end time first')),
              );
              return;
            }
            setDialogState(() {
              checkingAvailability = true;
              availabilityResult = null;
            });

            final startMins = startTime!.hour * 60 + startTime!.minute;
            final endMins = endTime!.hour * 60 + endTime!.minute;

            final results = await CORScheduleService.checkClubAvailability(
              clubId: widget.clubId,
              clubName: widget.clubName,
              eventDate: selectedDate!,
              eventStartMinutes: startMins,
              eventEndMinutes: endMins,
            );

            setDialogState(() {
              availabilityResult = results;
              checkingAvailability = false;
            });
          }

          final available =
              availabilityResult?.where((m) => m.isAvailable).toList() ?? [];
          final unavailable =
              availabilityResult?.where((m) => !m.isAvailable).toList() ?? [];

          return AlertDialog(
            title: const Text('Create Event'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Event details ──────────────────────────────────
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Event Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Date picker ────────────────────────────────────
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                            availabilityResult = null;
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(selectedDate == null
                          ? 'Pick Date'
                          : '${_dayName(selectedDate!.weekday)}, ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'),
                    ),
                    const SizedBox(height: 8),

                    // ── Time pickers ───────────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final t = await showTimePicker(
                                context: ctx,
                                initialTime: const TimeOfDay(hour: 8, minute: 0),
                              );
                              if (t != null) {
                                setDialogState(() {
                                  startTime = t;
                                  availabilityResult = null;
                                });
                              }
                            },
                            icon: const Icon(Icons.access_time, size: 16),
                            label: Text(
                              startTime == null
                                  ? 'Start Time'
                                  : startTime!.format(ctx),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final t = await showTimePicker(
                                context: ctx,
                                initialTime: const TimeOfDay(hour: 10, minute: 0),
                              );
                              if (t != null) {
                                setDialogState(() {
                                  endTime = t;
                                  availabilityResult = null;
                                });
                              }
                            },
                            icon: const Icon(Icons.access_time_filled, size: 16),
                            label: Text(
                              endTime == null
                                  ? 'End Time'
                                  : endTime!.format(ctx),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ── Availability check button ───────────────────────
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: checkingAvailability ? null : checkAvailability,
                        icon: checkingAvailability
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.people_alt, size: 18),
                        label: Text(checkingAvailability
                            ? 'Checking...'
                            : '🔍 Check Member Availability'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A237E),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),

                    // ── Availability results ───────────────────────────
                    if (availabilityResult != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Availability for ${_dayName(selectedDate!.weekday)} '
                              '${startTime!.format(ctx)} – ${endTime!.format(ctx)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 10),

                            // Available members
                            Row(
                              children: [
                                const Icon(Icons.check_circle,
                                    color: Colors.green, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Available (${available.length})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.green,
                                      fontSize: 13),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (available.isEmpty)
                              Text('  None',
                                  style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 12))
                            else
                              ...available.map((m) => Padding(
                                    padding:
                                        const EdgeInsets.only(left: 22, bottom: 3),
                                    child: Text(
                                      m.fullName,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  )),

                            const SizedBox(height: 10),

                            // Unavailable members
                            Row(
                              children: [
                                const Icon(Icons.cancel,
                                    color: Colors.red, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Has Class (${unavailable.length})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red,
                                      fontSize: 13),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (unavailable.isEmpty)
                              Text('  None',
                                  style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 12))
                            else
                              ...unavailable.map((m) => Padding(
                                    padding:
                                        const EdgeInsets.only(left: 22, bottom: 4),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.fullName,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500),
                                        ),
                                        ...m.conflictingClasses.map((c) => Text(
                                              '  ↳ ${c.subjectCode} ${c.timeLabel}',
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.red.shade400),
                                            )),
                                      ],
                                    ),
                                  )),

                            if (availabilityResult!
                                .any((m) => m.conflictingClasses.isEmpty && m.isAvailable && 
                                    !(availabilityResult!.any((x) => x.userId == m.userId && x.conflictingClasses.isNotEmpty)))) ...[
                              const SizedBox(height: 8),
                              Text(
                                '* Members without a COR uploaded are shown as available',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade400,
                                    fontStyle: FontStyle.italic),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final startMins = startTime != null
                      ? startTime!.hour * 60 + startTime!.minute
                      : null;
                  final endMins = endTime != null
                      ? endTime!.hour * 60 + endTime!.minute
                      : null;

                  await FirebaseFirestore.instance.collection('events').add({
                    'clubId': widget.clubId,
                    'clubName': widget.clubName,
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'location': locationCtrl.text.trim(),
                    'date': selectedDate != null
                        ? Timestamp.fromDate(selectedDate!)
                        : null,
                    'startMinutes': startMins,
                    'endMinutes': endMins,
                    'startTimeLabel': startTime?.format(ctx),
                    'endTimeLabel': endTime?.format(ctx),
                    'availabilitySnapshot': availabilityResult
                        ?.map((m) => {
                              'userId': m.userId,
                              'fullName': m.fullName,
                              'isAvailable': m.isAvailable,
                            })
                        .toList(),
                    'createdBy': FirebaseAuth.instance.currentUser?.uid,
                    'createdAt': FieldValue.serverTimestamp(),
                  });

                  await PushNotificationService.notifyNewEvent(
                    clubId: widget.clubId,
                    clubName: widget.clubName,
                    eventTitle: titleCtrl.text.trim(),
                    moderatorId: FirebaseAuth.instance.currentUser?.uid,
                  );

                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Event created ✅'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Create'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _dayName(int weekday) {
    const names = [
      '', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return names[weekday];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.clubId.isEmpty) {
      return const Center(child: Text('No club assigned.'));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateDialog,
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Create Event'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('events')
            .where('clubId', isEqualTo: widget.clubId)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event_outlined,
                      size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  Text('No events yet',
                      style: TextStyle(color: Colors.grey.shade500)),
                  const SizedBox(height: 8),
                  const Text('Tap + to create one'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final data = docs[i].data() as Map<String, dynamic>;
              final date = data['date'] as Timestamp?;
              final startLabel = data['startTimeLabel'] as String?;
              final endLabel = data['endTimeLabel'] as String?;
              final availability =
                  data['availabilitySnapshot'] as List<dynamic>?;
              final availCount =
                  availability?.where((m) => m['isAvailable'] == true).length;
              final totalCount = availability?.length;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF2E7D32).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.event,
                            color: Color(0xFF2E7D32)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['title'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                            if ((data['location'] ?? '').isNotEmpty)
                              Text('📍 ${data['location']}',
                                  style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12)),
                            if (date != null)
                              Text(
                                '📅 ${date.toDate().day}/${date.toDate().month}/${date.toDate().year}'
                                '${startLabel != null ? '  $startLabel' : ''}'
                                '${endLabel != null ? ' – $endLabel' : ''}',
                                style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12),
                              ),
                            // Availability summary badge
                            if (availability != null && totalCount != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius:
                                            BorderRadius.circular(6),
                                        border: Border.all(
                                            color: Colors.green.shade200),
                                      ),
                                      child: Text(
                                        '✅ $availCount available',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.green.shade700,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade50,
                                        borderRadius:
                                            BorderRadius.circular(6),
                                        border: Border.all(
                                            color: Colors.red.shade200),
                                      ),
                                      child: Text(
                                        '❌ ${totalCount - availCount!} has class',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.red.shade700,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red, size: 18),
                        onPressed: () => docs[i].reference.delete(),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
