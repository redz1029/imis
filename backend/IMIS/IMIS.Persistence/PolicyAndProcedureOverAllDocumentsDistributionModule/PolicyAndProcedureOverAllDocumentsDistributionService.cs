using Base.Primitives;
using IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionModule;
using IMIS.Domain;
using Microsoft.EntityFrameworkCore;

namespace IMIS.Persistence.PolicyAndProcedureOverAllDocumentsDistributionModule
{
    public class PolicyAndProcedureOverAllDocumentsDistributionService : IPAPOverAllDocumentsDistributionService
    {

        private readonly IPAPOverAllDocumentsDistributionRepository _repository;

        public PolicyAndProcedureOverAllDocumentsDistributionService(IPAPOverAllDocumentsDistributionRepository repository)
        {
            _repository = repository;
        }

        public async Task<PAPOverAllDocumentsDistributionDto?> GetByIdAsync(long id, CancellationToken cancellationToken)
        {
            var entity = await _repository.GetByIdWithListAsync(id, cancellationToken).ConfigureAwait(false);
            return entity != null ? new PAPOverAllDocumentsDistributionDto(entity) : null;
        }
        public async Task<PAPOverAllDocumentsDistributionDto> SaveOrUpdateAsync(PAPOverAllDocumentsDistributionDto dto, CancellationToken cancellationToken)
        {
            if (dto == null) throw new ArgumentNullException(nameof(dto));

            var context = _repository.GetDbContext();
            var set = context.Set<PolicyAndProcedureOverAllDocumentsDistribution>();

            var entity = await set
                .Include(x => x.OverAllDocumentDistributionList)
                .FirstOrDefaultAsync(x => !x.IsDeleted &&
                    (dto.Id != 0
                        ? x.Id == dto.Id
                        : x.PolicyAndProcedureId == dto.PolicyAndProcedureId),
                    cancellationToken)
                .ConfigureAwait(false);

            if (dto.Id != 0 && entity == null)
                throw new InvalidOperationException("Over All Document Distribution not found.");

            if (entity == null)
            {
                entity = new PolicyAndProcedureOverAllDocumentsDistribution
                {
                    Id = 0,
                    PolicyAndProcedureId = dto.PolicyAndProcedureId
                };

                set.Add(entity);
            }

            entity.PolicyAndProcedureId = dto.PolicyAndProcedureId;
            entity.PostingDate = dto.PostingDate;
            entity.IsControlledCopy = dto.IsControlledCopy;
            entity.IsMasterCopy = dto.IsMasterCopy;

            var incoming = dto.OverAllDocumentDistributionList ?? new();

            var incomingIds = incoming
                .Where(x => x.Id != 0)
                .Select(x => x.Id)
                .ToHashSet();

            foreach (var existingItem in entity.OverAllDocumentDistributionList
                .Where(x => !x.IsDeleted && !incomingIds.Contains(x.Id))
                .ToList())
            {
                existingItem.IsDeleted = true;
            }

            foreach (var item in incoming)
            {
                if (item.Id == 0)
                {
                    var newItem = item.ToEntity();
                    newItem.PolicyAndProcedureOverAllDocumentsDistributionId = entity.Id;
                    entity.OverAllDocumentDistributionList.Add(newItem);
                    continue;
                }

                var match = entity.OverAllDocumentDistributionList.FirstOrDefault(x => x.Id == item.Id && !x.IsDeleted);
                if (match != null)
                {
                    match.CopyHolderUserId = item.CopyHolderUserId;
                    match.OfficeId = item.OfficeId;
                    match.IssuanceDate = item.IssuanceDate;
                    match.IssuanceRevision = item.IssuanceRevision;
                    match.RetrievalDate = item.RetrievalDate;
                    match.RetrievalRevision = item.RetrievalRevision;
                }
            }

            await context.SaveChangesAsync(cancellationToken).ConfigureAwait(false);

            var saved = await set
                .AsNoTracking()
                .Include(x => x.OverAllDocumentDistributionList.Where(l => !l.IsDeleted))
                .FirstAsync(x => x.Id == entity.Id, cancellationToken)
                .ConfigureAwait(false);

            return new PAPOverAllDocumentsDistributionDto(saved);
        }

        public async Task SaveOrUpdateAsync<TEntity, TId>(BaseDto<TEntity, TId> dto, CancellationToken cancellationToken) where TEntity : Entity<TId>
        {
            if (dto is PAPOverAllDocumentsDistributionDto distributionDto)
            {
                await SaveOrUpdateAsync(distributionDto, cancellationToken).ConfigureAwait(false);
                return;
            }

            throw new NotImplementedException($"SaveOrUpdateAsync is not implemented for DTO: {dto.GetType().Name}");
        }
    }
}
