using Base.Primitives;

namespace IMIS.Domain
{
    public class PolicyAndProcedure : Entity<long>
    {
        public string? Title { get; set; }
        public string? ProcessOwner { get; set; }
        public string? RegulatoryStandard { get; set; }
        public DateTime EffectiveDate { get; set; }
        public int? SectionId { get; set; }
        public Office? Section { get; set; }
        public string? DocumentCode { get; set; }
        public string? Revision { get; set; }
        public string? Content { get; set; }     
        public bool? IsMasterCopy { get; set; }
        public bool? IsControlledCopy { get; set; }
        public string? MinutesAttachmentPath { get; set; }
        public bool? IsReceived { get; set; }
        public string? LocationForDocument { get; set; }
        public virtual ICollection<PolicyAndProcedureSignatory> PAPSignatories { get; set; } = new List<PolicyAndProcedureSignatory>();
        public virtual ICollection<PolicyAndProcedureHistoryLog> HistoryLogs { get; set; } = new List<PolicyAndProcedureHistoryLog>();
        public virtual ICollection<PolicyAndProcedureDCRRF> DCRRFs { get; set; } = new List<PolicyAndProcedureDCRRF>();
        public virtual ICollection<PolicyAndProcedureOfficeDocumentDistribution> OfficeDocumentDistributions { get; set; } = new List<PolicyAndProcedureOfficeDocumentDistribution>();
        public virtual ICollection<PolicyAndProcedureOverAllDocumentsDistribution> OverAllDocumentDistributionList { get; set; } = new List<PolicyAndProcedureOverAllDocumentsDistribution>();
    }
}
