using Base.Auths.Permissions;

namespace IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionModule
{
    public class PAPOverAllDocumentsDistributionPermission : BaseOperationPermission
    {
        public override string ModuleName => "PolicyAndProcedureOverAllDocumentsDistribution";
        public override string PermissionGroup => PermissionGrouper.Transaction;
        public string Delete => $"Delete{ModuleName}";
    }
}
