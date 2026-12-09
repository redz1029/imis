using Base.Auths.Permissions;
using Carter;
using IMIS.Application.PolicyAndProcedureOverAllDocumentsDistributionModule;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace IMIS.Presentation.PolicyAndProcedureOverAllDocumentsDistributionModule
{
    public class PolicyAndProcedureOverAllDocumentsDistributionEndPoints : CarterModule
    {
        private const string _policyAndProcedureOverAllDocumentDistribution = "Policy And Procedure Over All Document Distribution";
        public readonly PAPOverAllDocumentsDistributionPermission _pAPOverAllDocumentsDistributionPermission = new();
        public PolicyAndProcedureOverAllDocumentsDistributionEndPoints() : base("/PolicyAndProcedureOverAllDocumentDistribution") { }
        public override void AddRoutes(IEndpointRouteBuilder app)
        {
            app.MapGet("/{id:long}", async (long id, IPAPOverAllDocumentsDistributionService service, CancellationToken ct) =>
            {
                var result = await service.GetByIdAsync(id, ct).ConfigureAwait(false);
                return result != null ? Results.Ok(result) : Results.NotFound();
            })
            .WithTags(_policyAndProcedureOverAllDocumentDistribution)
            .CacheOutput(builder => builder.Expire(TimeSpan.FromMinutes(0)).Tag(_policyAndProcedureOverAllDocumentDistribution), true)
            .RequireAuthorization(e => e.RequireClaim(PermissionClaimType.Claim, _pAPOverAllDocumentsDistributionPermission.View));

            app.MapPost("/", async (PAPOverAllDocumentsDistributionDto dto, IPAPOverAllDocumentsDistributionService service, CancellationToken ct) =>
            {
                try
                {
                    var result = await service.SaveOrUpdateAsync(dto, ct).ConfigureAwait(false);
                    return Results.Ok(result);
                }
                catch (InvalidOperationException ex)
                {
                    return Results.NotFound(ex.Message);
                }
            })
           .WithTags(_policyAndProcedureOverAllDocumentDistribution)
           .RequireAuthorization(e => e.RequireClaim(PermissionClaimType.Claim, _pAPOverAllDocumentsDistributionPermission.Add));
        }
    }
}
