using System.Diagnostics.CodeAnalysis;
using Base.Primitives;
using IMIS.Domain;

namespace IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionListModule
{
    public class PolicyAndProcedureOverAllDocumentsDistributionListDto : BaseDto<PolicyAndProcedureOverAllDocumentsDistributionList, long>
    {
        public long PolicyAndProcedureOverAllDocumentsDistributionId { get; set; }
        public string? CopyHolderUserId { get; set; }
        public int? OfficeId { get; set; }
        public DateTime? IssuanceDate { get; set; }
        public string? IssuanceRevision { get; set; }
        public DateTime? RetrievalDate { get; set; }
        public string? RetrievalRevision { get; set; }

        public PolicyAndProcedureOverAllDocumentsDistributionListDto() { }

        [SetsRequiredMembers]
        public PolicyAndProcedureOverAllDocumentsDistributionListDto(PolicyAndProcedureOverAllDocumentsDistributionList entity)
        {
            Id = entity.Id;
            PolicyAndProcedureOverAllDocumentsDistributionId = entity.PolicyAndProcedureOverAllDocumentsDistributionId;
            CopyHolderUserId = entity.CopyHolderUserId;
            OfficeId = entity.OfficeId;
            IssuanceDate = entity.IssuanceDate;
            IssuanceRevision = entity.IssuanceRevision;
            RetrievalDate = entity.RetrievalDate;
            RetrievalRevision = entity.RetrievalRevision;
        }

        public override PolicyAndProcedureOverAllDocumentsDistributionList ToEntity()
        {
            return new PolicyAndProcedureOverAllDocumentsDistributionList
            {
                Id = Id,
                PolicyAndProcedureOverAllDocumentsDistributionId = PolicyAndProcedureOverAllDocumentsDistributionId,
                CopyHolderUserId = CopyHolderUserId,
                OfficeId = OfficeId,
                IssuanceDate = IssuanceDate,
                IssuanceRevision = IssuanceRevision,
                RetrievalDate = RetrievalDate,
                RetrievalRevision = RetrievalRevision
            };
        }
    }
}
