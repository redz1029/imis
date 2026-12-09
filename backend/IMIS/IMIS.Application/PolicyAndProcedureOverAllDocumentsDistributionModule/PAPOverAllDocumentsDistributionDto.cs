using System.Diagnostics.CodeAnalysis;
using Base.Primitives;
using IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionListModule;
using IMIS.Domain;

namespace IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionModule
{
    public class PAPOverAllDocumentsDistributionDto : BaseDto<PolicyAndProcedureOverAllDocumentsDistribution, long>
    {
        public long PolicyAndProcedureId { get; set; }
        public string? PolicyAndProcedureTitle { get; set; }
        public string? PolicyAndProcedureDocumentCode { get; set; }   
        public DateTime? PostingDate { get; set; }
        public bool? IsControlledCopy { get; set; }
        public bool? IsMasterCopy { get; set; }

        public List<PolicyAndProcedureOverAllDocumentsDistributionListDto> OverAllDocumentDistributionList { get; set; } = new();

        public PAPOverAllDocumentsDistributionDto() { }

        [SetsRequiredMembers]
        public PAPOverAllDocumentsDistributionDto(PolicyAndProcedureOverAllDocumentsDistribution entity)
        {
            Id = entity.Id;
            PolicyAndProcedureId = entity.PolicyAndProcedureId;
            PolicyAndProcedureTitle = entity.PolicyAndProcedure?.Title;
            PolicyAndProcedureDocumentCode = entity.PolicyAndProcedure?.DocumentCode;   
            PostingDate = entity.PostingDate;
            IsControlledCopy = entity.IsControlledCopy;
            IsMasterCopy = entity.IsMasterCopy;
            OverAllDocumentDistributionList = entity.OverAllDocumentDistributionList?
                .Where(x => !x.IsDeleted)
                .Select(x => new PolicyAndProcedureOverAllDocumentsDistributionListDto(x))
                .ToList() ?? new();
        }

        public override PolicyAndProcedureOverAllDocumentsDistribution ToEntity()
        {
            return new PolicyAndProcedureOverAllDocumentsDistribution
            {
                Id = Id,
                PolicyAndProcedureId = PolicyAndProcedureId,
                PostingDate = PostingDate,
                IsControlledCopy = IsControlledCopy,
                IsMasterCopy = IsMasterCopy,
            };
        }
    }
}
