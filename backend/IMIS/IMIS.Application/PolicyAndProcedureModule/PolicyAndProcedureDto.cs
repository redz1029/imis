using System.Diagnostics.CodeAnalysis;
using Base.Primitives;
using IMIS.Application.PolicyAndProcedureSignatoryModule;
using IMIS.Domain;

namespace IMIS.Application.PolicyAndProcedureModule
{
    public class PolicyAndProcedureDto : BaseDto<PolicyAndProcedure, long>
    {
        public string? Title { get; set; }
        public string? ProcessOwner { get; set; }
        public string? RegulatoryStandard { get; set; }
        public DateTime EffectiveDate { get; set; }
        public int? SectionId { get; set; }
        public string? OfficeName { get; set; }
        public string? DocumentCode { get; set; }
        public string? Revision { get; set; }
        public string? Content { get; set; }
        public bool? IsMasterCopy { get; set; }
        public bool? IsControlledCopy { get; set; }
        public bool? IsReceived { get; set; }
        public string? LocationForDocument { get; set; }
        public string? MinutesAttachmentPath { get; set; }

       
        public List<PolicyAndProcedureSignatoryDto>? PAPSignatories { get; set; }
        public bool IsDraft { get; set; } = true;
        public bool ForSignature { get; set; }
        public PolicyAndProcedureDto() { }

        [SetsRequiredMembers]
        public PolicyAndProcedureDto(PolicyAndProcedure policyAndProcedure)
        {
            this.Id = policyAndProcedure.Id;
            this.Title = policyAndProcedure.Title;
            this.ProcessOwner = policyAndProcedure.ProcessOwner;
            this.RegulatoryStandard = policyAndProcedure.RegulatoryStandard;
            this.EffectiveDate = policyAndProcedure.EffectiveDate;
            this.SectionId = policyAndProcedure.SectionId;
            this.OfficeName = policyAndProcedure.Section?.Name;
            this.DocumentCode = policyAndProcedure.DocumentCode;
            this.Revision = policyAndProcedure.Revision;
            this.Content = policyAndProcedure.Content;
            this.IsMasterCopy = policyAndProcedure.IsMasterCopy;
            this.IsControlledCopy = policyAndProcedure.IsControlledCopy;
            this.IsReceived = policyAndProcedure.IsReceived;
            this.LocationForDocument = policyAndProcedure.LocationForDocument;
            this.MinutesAttachmentPath = policyAndProcedure.MinutesAttachmentPath;
            this.IsDeleted = policyAndProcedure.IsDeleted;
            this.RowVersion = policyAndProcedure.RowVersion;
        }

        public override PolicyAndProcedure ToEntity()
        {
            return new PolicyAndProcedure()
            {
                Id = Id,
                Title = Title,
                ProcessOwner = ProcessOwner,
                RegulatoryStandard = RegulatoryStandard,
                EffectiveDate = EffectiveDate,
                SectionId = SectionId,
                DocumentCode = DocumentCode,
                Revision = Revision,
                Content = Content,
                IsMasterCopy = IsMasterCopy,
                IsControlledCopy = IsControlledCopy,
                IsReceived = IsReceived,
                LocationForDocument = LocationForDocument,
                MinutesAttachmentPath = MinutesAttachmentPath,
                RowVersion = this.RowVersion
            };
        }
    }
}