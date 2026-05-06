/// Normalizes Firestore `role` for comparisons (trim, lowercase, spaces → underscores).
String normalizedUserRole(dynamic raw) {
  if (raw == null) return 'user';
  return raw
      .toString()
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s-]+'), '_');
}

bool isSuperAdminRole(dynamic raw) => normalizedUserRole(raw) == 'super_admin';

bool isCompanyAdminRole(dynamic raw) => normalizedUserRole(raw) == 'admin';

bool isAdminLikeRole(dynamic raw) =>
    isSuperAdminRole(raw) || isCompanyAdminRole(raw);
