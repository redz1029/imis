using Base.Abstractions;
using IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionModule;
using IMIS.Domain;
using Microsoft.EntityFrameworkCore;

namespace IMIS.Persistence.PolicyAndProcedureOverAllDocumentsDistributionModule
{
    public class PolicyAndProcedureOverAllDocumentsDistributionRepository : BaseRepository<PolicyAndProcedureOverAllDocumentsDistribution, long, ImisDbContext, User>, IPAPOverAllDocumentsDistributionRepository
    {
        public PolicyAndProcedureOverAllDocumentsDistributionRepository(ImisDbContext dbContext) : base(dbContext)
        {
        }

        public async Task<PolicyAndProcedureOverAllDocumentsDistribution?> GetByIdWithListAsync(long policyAndProcedureId, CancellationToken cancellationToken)
        {
            return await ReadOnlyDbContext.Set<PolicyAndProcedureOverAllDocumentsDistribution>()
            .AsNoTracking()
            .Include(x => x.PolicyAndProcedure)
            .Include(x => x.OverAllDocumentDistributionList.Where(l => !l.IsDeleted))
            .FirstOrDefaultAsync(x => x.PolicyAndProcedureId == policyAndProcedureId && !x.IsDeleted, cancellationToken)
            .ConfigureAwait(false);
        }
    }
}
