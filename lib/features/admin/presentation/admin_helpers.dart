import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/admin_providers.dart';

String newAdminId(String prefix) =>
    '$prefix-${DateTime.now().microsecondsSinceEpoch}';

void invalidateAdminData(WidgetRef ref) {
  ref
    ..invalidate(adminUsersProvider)
    ..invalidate(adminClassesProvider)
    ..invalidate(adminSubjectsProvider)
    ..invalidate(adminTermsProvider)
    ..invalidate(adminAssignmentsProvider)
    ..invalidate(adminAnnouncementsProvider)
    ..invalidate(adminOverviewProvider);
}
