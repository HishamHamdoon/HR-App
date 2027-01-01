using Emp.Web.Dtos;
using Emp.Web.Models.Dtos;
using EMP.Web.Models.Dtos;

namespace EMP.Web.Services.IServices
{
    public interface ISalaryService
    {
        Task<ResponseDto> GetSalariesAsync();
        Task<ResponseDto> CreateSalaryAsync(CreateSalaryDto createSalaryDto);
        Task<ResponseDto> GetSalaryAsync(int id);
        Task<ResponseDto> DeleteSalaryAsync(int id);
        Task<ResponseDto> UpdateSalaryAsync(SalaryDto salaryDto);

        /// <summary>The signed-in employee's own salary (GET api/Salary/mine).</summary>
        Task<ResponseDto> GetMySalaryAsync();
        /// <summary>The signed-in employee's own payslips, newest first (GET api/Payrolls/mine).</summary>
        Task<ResponseDto> GetMyPayrollsAsync();
    }
}
