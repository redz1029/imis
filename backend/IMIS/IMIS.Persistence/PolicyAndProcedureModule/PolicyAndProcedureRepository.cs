using Base.Abstractions;
using Base.Pagination;
using IMIS.Application.PolicyAndProcedureModule;
using IMIS.Domain;
using Microsoft.EntityFrameworkCore;

namespace IMIS.Persistence.PolicyAndProcedureModule
{
    public class PolicyAndProcedureRepository : BaseRepository<PolicyAndProcedure, long, ImisDbContext, User>, IPolicyAndProcedureRepository
    {
        public PolicyAndProcedureRepository(ImisDbContext dbContext) : base(dbContext)
        {
        }

        public async Task<List<PolicyAndProcedureSignatory>> GetByPgsIdForSoftDeleteAsync(long papId, CancellationToken cancellationToken)
        {
            return await ReadOnlyDbContext
                .Set<PolicyAndProcedureSignatory>()
                .Where(x => x.PAPId == papId)
                .ToListAsync(cancellationToken);
        }
      
        public async Task<HashSet<long>> GetCopyHolderPapIdsAsync(string userId, CancellationToken cancellationToken)
        {
            var ids = await ReadOnlyDbContext
                .Set<PolicyAndProcedureOfficeDocumentDistributionList>()
                .AsNoTracking()
                .Where(l => !l.IsDeleted
                    && l.PolicyAndProcedureOfficeDocumentDistribution != null
                    && !l.PolicyAndProcedureOfficeDocumentDistribution.IsDeleted
                    && l.PolicyAndProcedureOfficeDocumentDistribution.PolicyAndProcedure != null
                    && !l.PolicyAndProcedureOfficeDocumentDistribution.PolicyAndProcedure.IsDeleted
                    && l.PolicyAndProcedureOfficeDocumentDistribution.PolicyAndProcedure.IsMasterCopy == true
                    && l.PolicyAndProcedureOfficeDocumentDistribution.PolicyAndProcedure.IsControlledCopy == true
                    && (l.CopyHolderUserId == userId
                        || (l.Office != null
                            && l.Office.UserOffices!.Any(u =>
                                u.UserId == userId && u.IsActive && !u.IsDeleted))))
                .Select(l => l.PolicyAndProcedureOfficeDocumentDistribution!.PolicyAndProcedureId)
                .Distinct()
                .ToListAsync(cancellationToken)
                .ConfigureAwait(false);

            return ids.ToHashSet();
        }
        
        public async Task<List<PolicyAndProcedure>> GetFilteredCandidatesAsync(PolicyAndProcedureFilter filter, string userId, bool viewAll, bool includeChildOffices, CancellationToken cancellationToken)
        {
            IQueryable<PolicyAndProcedure> query = _entities
                .AsNoTracking()
                .Where(p => !p.IsDeleted);

            if (!viewAll)
            {
                query = query.Where(p =>
                    (p.Section != null &&
                     p.Section.UserOffices!.Any(u => u.UserId == userId && u.IsActive && !u.IsDeleted))

                    || (includeChildOffices &&
                        p.Section != null &&
                        p.Section.ParentOffice != null &&
                        p.Section.ParentOffice.UserOffices!.Any(u => u.UserId == userId && u.IsActive && !u.IsDeleted))

                    || p.PAPSignatories.Any(s => !s.IsDeleted)

                    || (p.IsMasterCopy == true
                        && p.IsControlledCopy == true
                        && p.OfficeDocumentDistributions.Any(d => !d.IsDeleted
                        && d.OfficeDocumentDistributionList.Any(l => !l.IsDeleted
                        && (l.CopyHolderUserId == userId || (l.Office != null
                        && l.Office.UserOffices!.Any(u => u.UserId == userId && u.IsActive && !u.IsDeleted)))))));
            }

            if (filter.sectionId.HasValue)
            {
                query = query.Where(p => p.SectionId == filter.sectionId.Value || p.Section!.ParentOfficeId == filter.sectionId.Value);
            }

            if (filter.isMasterCopy.HasValue)
            {
                query = filter.isMasterCopy.Value
                    ? query.Where(p => p.IsMasterCopy == true)
                    : query.Where(p => p.IsMasterCopy != true);
            }

            if (filter.fromDate.HasValue)
                query = query.Where(p => p.EffectiveDate >= filter.fromDate.Value);

            if (filter.toDate.HasValue)
                query = query.Where(p => p.EffectiveDate <= filter.toDate.Value);

            if (!string.IsNullOrWhiteSpace(filter.search))
            {
                var term = filter.search.Trim();
                query = query.Where(p =>
                    (p.Title != null && p.Title.Contains(term)) ||
                    (p.DocumentCode != null && p.DocumentCode.Contains(term)));
            }

            return await query
                .Include(p => p.Section)
                    .ThenInclude(o => o!.UserOffices)
                .Include(p => p.Section)
                    .ThenInclude(o => o!.ParentOffice)
                .Include(p => p.PAPSignatories)
                .OrderByDescending(p => p.Id)
                .ToListAsync(cancellationToken)
                .ConfigureAwait(false);
        }

        public async Task<PolicyAndProcedure?> GetByIdAsync(long id, CancellationToken cancellationToken)
        {
            return await _entities
                .AsNoTracking()
                .Include(p => p.Section)
                    .ThenInclude(o => o!.UserOffices)
                .Include(p => p.Section)
                    .ThenInclude(o => o!.ParentOffice)
                .Include(p => p.PAPSignatories)
                .FirstOrDefaultAsync(p => p.Id == id, cancellationToken)
                .ConfigureAwait(false);
        }

        public async Task<PolicyAndProcedure?> GetWithIncludesAsync(long id, CancellationToken cancellationToken)
        {
            return await _entities
                .Include(p => p.Section)
                    .ThenInclude(o => o!.UserOffices)
                .Include(p => p.Section)
                    .ThenInclude(o => o!.ParentOffice)
                .Include(p => p.PAPSignatories)
                .Include(p => p.HistoryLogs)
                    .ThenInclude(h => h.HistoryLogLists)
                .Include(p => p.DCRRFs)
                .Include(p => p.OfficeDocumentDistributions)
                .Include(p => p.OverAllDocumentDistributionList)
                .FirstOrDefaultAsync(p => p.Id == id, cancellationToken)
                .ConfigureAwait(false);
        }

        public async Task<PolicyAndProcedure?> GetByIdForSoftDeleteAsync(int id, CancellationToken cancellationToken)
        {
            return await ReadOnlyDbContext
                .Set<PolicyAndProcedure>()
                .FirstOrDefaultAsync(
                    d => d.Id == id,
                    cancellationToken)
                .ConfigureAwait(false);
        }

        public async Task<EntityPageList<PolicyAndProcedure, long>> GetPaginatedAsync(int page, int pageSize, CancellationToken cancellationToken)
        {
            var query = _entities
                .AsNoTracking()
                .Include(p => p.Section)
                    .ThenInclude(o => o!.UserOffices)
                .Include(p => p.Section)
                    .ThenInclude(o => o!.ParentOffice)
                .Include(p => p.PAPSignatories)
                .OrderByDescending(p => p.Id);

            return await EntityPageList<PolicyAndProcedure, long>.CreateAsync(query, page, pageSize, cancellationToken).ConfigureAwait(false);
        }
    }
}