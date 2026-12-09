using Base.Abstractions;
using IMIS.Domain;

namespace IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionModule
{
    public interface IPAPOverAllDocumentsDistributionRepository : IRepository<PolicyAndProcedureOverAllDocumentsDistribution, long>
    {
        Task<PolicyAndProcedureOverAllDocumentsDistribution?> GetByIdWithListAsync(long id, CancellationToken cancellationToken);
    }
}
