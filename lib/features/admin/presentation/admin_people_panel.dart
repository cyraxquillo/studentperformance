import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/portal_search_bar.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../application/admin_providers.dart';
import 'admin_helpers.dart';

class AdminPeoplePanel extends ConsumerStatefulWidget {
  const AdminPeoplePanel({super.key});

  @override
  ConsumerState<AdminPeoplePanel> createState() => _AdminPeoplePanelState();
}

class _AdminPeoplePanelState extends ConsumerState<AdminPeoplePanel> {
  final _searchController = TextEditingController();
  String _query = '';
  UserRole? _roleFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider(_query));
    final currentUser = ref.watch(authUserProvider).value;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'People',
                  subtitle: 'Manage accounts, roles, and parent-child links',
                  action: FilledButton.icon(
                    onPressed: () => _editUser(context),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Add user'),
                  ),
                ),
                const SizedBox(height: 16),
                PortalSearchBar(
                  controller: _searchController,
                  hintText: 'Search name, email, or role',
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All roles'),
                      selected: _roleFilter == null,
                      onSelected: (_) => setState(() => _roleFilter = null),
                    ),
                    ...UserRole.values.map(
                      (role) => ChoiceChip(
                        label: Text(role.label),
                        selected: _roleFilter == role,
                        onSelected: (_) => setState(() => _roleFilter = role),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: usersAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => ErrorState(
                      message: 'Could not load school users: $error',
                      onRetry: () => ref.invalidate(adminUsersProvider(_query)),
                    ),
                    data: (users) {
                      final filtered = users
                          .where(
                            (user) =>
                                _roleFilter == null || user.role == _roleFilter,
                          )
                          .toList(growable: false);
                      if (filtered.isEmpty) {
                        return const EmptyState(
                          icon: Icons.people_outline_rounded,
                          title: 'No matching accounts',
                          message: 'Try another search or add a new user.',
                        );
                      }
                      return ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final user = filtered[index];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  user.displayName.isEmpty
                                      ? '?'
                                      : user.displayName[0].toUpperCase(),
                                ),
                              ),
                              title: Text(user.displayName),
                              subtitle: Text(
                                '${user.email}\n${user.role.label} · ${user.isActive ? 'Active' : 'Inactive'}',
                              ),
                              isThreeLine: true,
                              trailing: Wrap(
                                spacing: 2,
                                children: [
                                  if (user.role == UserRole.parent)
                                    IconButton(
                                      tooltip: 'Link a child',
                                      onPressed: () =>
                                          _linkChild(context, user),
                                      icon: const Icon(
                                        Icons.family_restroom_rounded,
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: 'Edit user',
                                    onPressed: () => _editUser(context, user),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: user.isActive
                                        ? 'Deactivate account'
                                        : 'Activate account',
                                    onPressed: currentUser?.id == user.id
                                        ? null
                                        : () => _setActive(user),
                                    icon: Icon(
                                      user.isActive
                                          ? Icons.person_off_outlined
                                          : Icons.person_outline_rounded,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editUser(BuildContext context, [AppUser? user]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AdminUserEditorDialog(user: user),
    );
    if (saved == true) invalidateAdminData(ref);
  }

  Future<void> _linkChild(BuildContext context, AppUser parent) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ParentChildLinkDialog(parent: parent),
    );
    if (saved == true) invalidateAdminData(ref);
  }

  Future<void> _setActive(AppUser user) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .setUserActive(userId: user.id, active: !user.isActive);
      invalidateAdminData(ref);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update account: $error')),
      );
    }
  }
}

class AdminUserEditorDialog extends ConsumerStatefulWidget {
  const AdminUserEditorDialog({super.key, this.user});

  final AppUser? user;

  @override
  ConsumerState<AdminUserEditorDialog> createState() =>
      _AdminUserEditorDialogState();
}

class _AdminUserEditorDialogState extends ConsumerState<AdminUserEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.user?.displayName ?? '',
  );
  late final _emailController = TextEditingController(
    text: widget.user?.email ?? '',
  );
  final _passwordController = TextEditingController();
  late UserRole _role = widget.user?.role ?? UserRole.student;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.user == null ? 'Add school user' : 'Edit school user'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) =>
                    value == null ||
                        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value.trim())
                    ? 'Enter a valid email'
                    : null,
              ),
              if (widget.user == null) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Temporary password',
                    helperText: 'At least 8 characters',
                  ),
                  validator: (value) => value == null || value.length < 8
                      ? 'At least 8 characters'
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<UserRole>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: UserRole.values
                    .map(
                      (role) => DropdownMenuItem(
                        value: role,
                        child: Text(role.label),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (role) {
                        if (role != null) setState(() => _role = role);
                      },
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Save'),
      ),
    ],
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = ref.read(adminRepositoryProvider);
    try {
      final user = widget.user;
      if (user == null) {
        await repository.createUser(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
          role: _role,
        );
      } else {
        await repository.updateUser(
          user.copyWith(
            email: _emailController.text,
            displayName: _nameController.text,
            role: _role,
          ),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }
}

class ParentChildLinkDialog extends ConsumerStatefulWidget {
  const ParentChildLinkDialog({required this.parent, super.key});

  final AppUser parent;

  @override
  ConsumerState<ParentChildLinkDialog> createState() =>
      _ParentChildLinkDialogState();
}

class _ParentChildLinkDialogState extends ConsumerState<ParentChildLinkDialog> {
  String? _studentId;
  String? _error;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(adminUsersProvider(''));
    return AlertDialog(
      title: Text('Link child to ${widget.parent.displayName}'),
      content: SizedBox(
        width: 380,
        child: users.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              ErrorState(message: 'Could not load students: $error'),
          data: (allUsers) {
            final students = allUsers
                .where(
                  (user) =>
                      user.role == UserRole.student &&
                      !widget.parent.childIds.contains(user.id),
                )
                .toList(growable: false);
            if (students.isEmpty) {
              return const EmptyState(
                title: 'No students available',
                message: 'All student accounts are already linked.',
              );
            }
            _studentId ??= students.first.id;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _studentId,
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: students
                      .map(
                        (student) => DropdownMenuItem(
                          value: student.id,
                          child: Text(student.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _studentId = value),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!),
                ],
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving || _studentId == null ? null : _link,
          child: const Text('Link child'),
        ),
      ],
    );
  }

  Future<void> _link() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .linkParentToStudent(
            parentId: widget.parent.id,
            studentId: _studentId!,
          );
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }
}
