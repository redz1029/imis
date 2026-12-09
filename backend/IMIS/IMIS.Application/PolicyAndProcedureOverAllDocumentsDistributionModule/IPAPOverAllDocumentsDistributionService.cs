using Base.Abstractions;

namespace IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionModule
{
    public interface IPAPOverAllDocumentsDistributionService : IService
    {
        Task<PAPOverAllDocumentsDistributionDto?> GetByIdAsync(long id, CancellationToken cancellationToken);
        Task<PAPOverAllDocumentsDistributionDto> SaveOrUpdateAsync(PAPOverAllDocumentsDistributionDto dto, CancellationToken cancellationToken);
    }
}
