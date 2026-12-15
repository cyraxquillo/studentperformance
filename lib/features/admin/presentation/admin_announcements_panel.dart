import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/domain/school_models.dart';
import '../application/admin_providers.dart';

class AdminAnnouncementsPanel extends ConsumerStatefulWidget {
  const AdminAnnouncementsPanel({super.key});

  @override
  ConsumerState<AdminAnnouncementsPanel> createState() =>
      _AdminAnnouncementsPanelState();
}

class _AdminAnnouncementsPanelState
    extends ConsumerState<AdminAnnouncementsPanel> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final Set<UserRole> _roles = UserRole.values.toSet();
  final Set<String> _classIds = {};
  String? _error;
  bool _posting = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final announcements = ref.watch(adminAnnouncementsProvider);
    final classes = ref.watch(adminClassesProvider);
    final user = ref.watch(authUserProvider).value;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SectionHeader(
              title: 'Announcements',
              subtitle: 'Share updates with selected roles and classes',
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Post an announcement',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _title,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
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
                      'Audience roles',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Wrap(
                      spacing: 8,
                      children: UserRole.values
                          .map(
                            (role) => FilterChip(
                              label: Text(role.label),
                              selected: _roles.contains(role),
                              onSelected: _posting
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
                    const SizedBox(height: 8),
                    Text(
                      'Audience classes (leave empty for all classes)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    classes.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (error, _) => ErrorState(
                        message: 'Could not load classes: $error',
                        onRetry: () => ref.invalidate(adminClassesProvider),
                      ),
                      data: (classList) => classList.isEmpty
                          ? const Text('No classes are available.')
                          : Wrap(
                              spacing: 8,
                              children: classList
                                  .map(
                                    (schoolClass) => FilterChip(
                                      label: Text(
                                        '${schoolClass.name} — ${schoolClass.section}',
                                      ),
                                      selected: _classIds.contains(
                                        schoolClass.id,
                                      ),
                                      onSelected: _posting
                                          ? null
                                          : (selected) => setState(() {
                                              if (selected) {
                                                _classIds.add(schoolClass.id);
                                              } else {
                                                _classIds.remove(
                                                  schoolClass.id,
                                                );
                                              }
                                            }),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _posting || user == null ? null : _post,
                      icon: const Icon(Icons.send_rounded),
                      label: Text(_posting ? 'Posting…' : 'Post announcement'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Recent announcements',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            announcements.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorState(
                message: 'Could not load announcements: $error',
                onRetry: () => ref.invalidate(adminAnnouncementsProvider),
              ),
              data: (items) => items.isEmpty
                  ? const EmptyState(
                      icon: Icons.campaign_outlined,
                      title: 'No announcements yet',
                      message: 'Posted updates will be listed here.',
                    )
                  : Column(
                      children: items
                          .map((item) => _AnnouncementCard(announcement: item))
                          .toList(growable: false),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _post() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      setState(() => _error = 'Enter both a title and a message.');
      return;
    }
    if (_roles.isEmpty) {
      setState(() => _error = 'Select at least one audience role.');
      return;
    }
    final author = ref.read(authUserProvider).value;
    if (author == null) {
      setState(() => _error = 'Your administrator session has expired.');
      return;
    }
    setState(() {
      _posting = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .postAnnouncement(
            title: _title.text,
            body: _body.text,
            authorId: author.id,
            roles: _roles.toList(growable: false),
            classIds: _classIds.toList(growable: false),
          );
      if (!mounted) return;
      _title.clear();
      _body.clear();
      _classIds.clear();
      setState(() => _posting = false);
      ref.invalidate(adminAnnouncementsProvider);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _posting = false;
        _error = 'Could not post announcement: $error';
      });
    }
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.announcement});

  final Announcement announcement;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.campaign_outlined)),
      title: Text(announcement.title),
      subtitle: Text(
        '${announcement.body}\n${announcement.roles.map((role) => role.label).join(', ')} · ${announcement.classIds.isEmpty ? 'All classes' : '${announcement.classIds.length} classes'} · ${announcement.createdAt.toLocal()}',
      ),
      isThreeLine: true,
    ),
  );
}
