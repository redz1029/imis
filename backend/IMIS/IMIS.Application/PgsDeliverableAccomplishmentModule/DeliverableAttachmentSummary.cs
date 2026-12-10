namespace IMIS.Application.PgsDeliverableAccomplishmentModule
{
    public sealed record DeliverableAttachmentSummary(
        int AttachmentCount,
        DateTime? LatestPostingDate,
        double? LatestPercentAccomplished);
}
