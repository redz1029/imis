using Base.Auths.Permissions;

namespace IMIS.Application.IqaPagesModule
{
    /// <summary>
    /// Who sees the Clause Library page of the ISO menu ("View Clause Library").
    /// A role without it does not get the menu entry.
    /// </summary>
    public class ClauseLibraryPermission : BaseOperationPermission
    {
        public override string ModuleName => "ClauseLibrary";
        public override string PermissionGroup => PermissionGrouper.IQAManagement;
    }

    /// <summary>
    /// Who sees the IQA History page of the ISO menu ("View Iqa History").
    /// A role without it does not get the menu entry.
    /// </summary>
    public class IqaHistoryPermission : BaseOperationPermission
    {
        public override string ModuleName => "IqaHistory";
        public override string PermissionGroup => PermissionGrouper.IQAManagement;
    }
}
