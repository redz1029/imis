using Base.Pagination;
using IMIS.Domain;

namespace IMIS.Application.PolicyAndProcedureModule
{
    public class PolicyAndProcedureDtoPageList : PageList
    {
        public List<PolicyAndProcedureDto> Items { get; set; } = new();
        public int TotalCountMasterList { get; set; }
        public int IsDraftTotal { get; set; }
        public int ForApprovalTotal { get; set; }

        private PolicyAndProcedureDtoPageList() { }

        public static PolicyAndProcedureDtoPageList Create(
            List<PolicyAndProcedure> entities,
            int page,
            int pageSize,
            int totalCount,
            int totalCountMasterList,
            int isDraftTotal,
            int forApprovalTotal)
        {
            return new PolicyAndProcedureDtoPageList
            {
                Items = entities.Select(e => new PolicyAndProcedureDto(e)).ToList(),
                Page = page,
                PageSize = pageSize,
                TotalCount = totalCount,
                TotalCountMasterList = totalCountMasterList,
                IsDraftTotal = isDraftTotal,
                ForApprovalTotal = forApprovalTotal
            };
        }
    }
}
