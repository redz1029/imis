using Base.Abstractions;
using IMIS.Application.PolicyAndProcedureOfficeDocumentDistributionModule;
using IMIS.Domain;

namespace IMIS.Application.PolicyAndProcedureHistoryLogModule
{
    public interface IPolicyAndProcedureHistoryLogRepository : IRepository<PolicyAndProcedureHistoryLog, long>
    {
        Task<PolicyAndProcedureHistoryLog?> GetByIdWithListAsync(long id, CancellationToken cancellationToken);
        Task<long?> GetHistoryLogIdByPolicyAndProcedureIdAsync(long policyAndProcedureId, CancellationToken cancellationToken);
        Task<List<PAPOfficeDocumentDistributionHistoryRevisionDto>> GetRevisionsByHistoryLogIdAsync(long historyLogId, CancellationToken cancellationToken);
    }
}
