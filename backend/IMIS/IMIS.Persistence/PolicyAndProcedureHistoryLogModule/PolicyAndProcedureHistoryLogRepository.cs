using Base.Abstractions;
using IMIS.Application.PolicyAndProcedureHistoryLogModule;
using IMIS.Application.PolicyAndProcedureOfficeDocumentDistributionModule;
using IMIS.Domain;
using Microsoft.EntityFrameworkCore;

namespace IMIS.Persistence.PolicyAndProcedureHistoryLogModule
{
    public class PolicyAndProcedureHistoryLogRepository : BaseRepository<PolicyAndProcedureHistoryLog, long, ImisDbContext, User>, IPolicyAndProcedureHistoryLogRepository
    {

        public PolicyAndProcedureHistoryLogRepository(ImisDbContext dbContext) : base(dbContext)
        {
        }
        public async Task<long?> GetHistoryLogIdByPolicyAndProcedureIdAsync(long policyAndProcedureId, CancellationToken cancellationToken)
        {
            return await ReadOnlyDbContext.Set<PolicyAndProcedureHistoryLog>()
                .AsNoTracking()
                .Where(x => x.PolicyAndProcedureId == policyAndProcedureId && !x.IsDeleted)
                .Select(x => (long?)x.Id)
                .FirstOrDefaultAsync(cancellationToken)
                .ConfigureAwait(false);
        }

        public async Task<List<PAPOfficeDocumentDistributionHistoryRevisionDto>> GetRevisionsByHistoryLogIdAsync(long historyLogId, CancellationToken cancellationToken)
        {
            return await ReadOnlyDbContext.Set<PolicyAndProcedureHistoryLogList>()
                .AsNoTracking()
                .Where(x => x.PolicyAndProcedureHistoryLogId == historyLogId && !x.IsDeleted)
                .OrderBy(x => x.Date)
                .Select(x => new PAPOfficeDocumentDistributionHistoryRevisionDto
                {
                    Date = x.Date,
                    Revision = x.Revision
                })
                .ToListAsync(cancellationToken)
                .ConfigureAwait(false);
        }
        public async Task<PolicyAndProcedureHistoryLog?> GetByIdWithListAsync(long policyAndProcedureId, CancellationToken cancellationToken)
        {           
            return await ReadOnlyDbContext.Set<PolicyAndProcedureHistoryLog>()
            .AsNoTracking()
            .Include(x => x.PolicyAndProcedure)
            .Include(x => x.HistoryLogLists.Where(l => !l.IsDeleted))
            .FirstOrDefaultAsync(x => x.PolicyAndProcedureId == policyAndProcedureId && !x.IsDeleted, cancellationToken)
            .ConfigureAwait(false);
        }
    }
}