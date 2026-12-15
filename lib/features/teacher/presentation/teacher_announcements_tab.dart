import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../application/teacher_providers.dart';

class TeacherAnnouncementsTab extends ConsumerStatefulWidget {
  const TeacherAnnouncementsTab({required this.details, super.key});

  final TeacherClassDetails details;

  @override
  ConsumerState<TeacherAnnouncementsTab> createState() =>
      _TeacherAnnouncementsTabState();
}

class _TeacherAnnouncementsTabState
    extends ConsumerState<TeacherAnnouncementsTab> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final Set<UserRole> _roles = {UserRole.student, UserRole.parent};
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const SectionHeader(
        title: 'Class announcement',
        subtitle: 'Send an update to students and families in this class',
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.details.schoolClass.name} — ${widget.details.schoolClass.section}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('teacherAnnouncementTitle'),
                controller: _title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('teacherAnnouncementBody'),
                controller: _body,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Notify roles',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Wrap(
                spacing: 8,
                children: [UserRole.student, UserRole.parent]
                    .map(
                      (role) => FilterChip(
                        label: Text(role.label),
                        selected: _roles.contains(role),
                        onSelected: _sending
                            ? null
                            : (selected) => setState(() {
                                if (selected) {
                                  _roles.add(role);
                                } else {
                                  _roles.remove(role);
                                }
                              }),
                      ),
                    )
                    .toList(growable: false),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_rounded),
                label: Text(_sending ? 'Sending…' : 'Send to this class'),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Future<void> _send() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      setState(() => _error = 'Enter both a title and a message.');
      return;
    }
    if (_roles.isEmpty) {
      setState(() => _error = 'Select at least one recipient role.');
      return;
    }
    final teacher = ref.read(authUserProvider).value;
    if (teacher == null) {
      setState(() => _error = 'Your teacher session has expired.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(schoolRepositoryProvider)
          .postAnnouncement(
            title: _title.text,
            body: _body.text,
            authorId: teacher.id,
            roles: _roles.toList(growable: false),
            classIds: [widget.details.schoolClass.id],
          );
      if (!mounted) return;
      _title.clear();
      _body.clear();
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Announcement sent to this class.')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'Could not send announcement: $error';
      });
    }
  }
}
