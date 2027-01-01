using Emp.Web.Models.Dtos;

namespace EMP.Web.Services.IServices
{
    /// <summary>Admin payroll operations (the Payroll page). All calls require the Admin role.</summary>
    public interface IPayrollService
    {
        Task<ResponseDto?> GetByMonthAsync(DateTime month);
        Task<ResponseDto?> GenerateAsync(DateTime month);
        Task<ResponseDto?> MarkPaidAsync(int payrollId);
        Task<ResponseDto?> MarkMonthPaidAsync(DateTime month);
    }
}
