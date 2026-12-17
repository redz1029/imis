/// Permissions of the ISO menu pages that are not a record type of their own.
/// They match the backend's ClauseLibraryPermission and IqaHistoryPermission
/// ("ViewClauseLibrary" / "ViewIqaHistory" shown with spaces, like the other
/// permission names).
class IqaPagePermissions {
  IqaPagePermissions._();

  static const String viewClauseLibrary = 'View Clause Library';
  static const String viewIqaHistory = 'View Iqa History';
}
