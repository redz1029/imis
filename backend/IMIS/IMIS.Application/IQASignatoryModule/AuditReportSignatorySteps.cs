namespace IMIS.Application.IQASignatoryModule
{
    /// <summary>
    /// The Audit Report: Draft -> (submitted by the Auditor Team Leader) For
    /// Approval -> Approved or Disapproved by the auditee, the Department Head
    /// of the audited office. That step is not a signatory template (the head
    /// differs per report), so its row has no template and takes its label here.
    /// </summary>
    public static class AuditReportSignatorySteps
    {
        public const string EntityType = "AuditReport";
        public const string AcknowledgeLabel = "Approved by";
        public const string AcknowledgePosition = "Department Head (Auditee)";
        public const string DepartmentHeadRole = "Department Head";
    }
}
