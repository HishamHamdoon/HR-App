using Emp.Web.Models.Dtos;
using Emp.Web.Utility;
using EMP.Web.Models.Dtos;
using EMP.Web.Services.IServices;

namespace EMP.Web.Services
{
    public class PayrollService : IPayrollService
    {
        private readonly IBaseService _baseService;

        public PayrollService(IBaseService baseService)
        {
            _baseService = baseService;
        }

        private static string Month(DateTime month) => $"{month:yyyy-MM}-01";

        public Task<ResponseDto?> GetByMonthAsync(DateTime month) => _baseService.SendAsync(new RequestDto
        {
            ApiType = SD.ApiType.Get,
            Url = $"{SD.ApiBaseUrl}/api/Payrolls/by-month?month={Month(month)}"
        });

        public Task<ResponseDto?> GenerateAsync(DateTime month) => _baseService.SendAsync(new RequestDto
        {
            ApiType = SD.ApiType.Post,
            Url = $"{SD.ApiBaseUrl}/api/Payrolls/generate-monthly-payroll?forMonth={Month(month)}"
        });

        public Task<ResponseDto?> MarkPaidAsync(int payrollId) => _baseService.SendAsync(new RequestDto
        {
            ApiType = SD.ApiType.Post,
            Url = $"{SD.ApiBaseUrl}/api/Payrolls/{payrollId}/mark-paid"
        });

        public Task<ResponseDto?> MarkMonthPaidAsync(DateTime month) => _baseService.SendAsync(new RequestDto
        {
            ApiType = SD.ApiType.Post,
            Url = $"{SD.ApiBaseUrl}/api/Payrolls/mark-month-paid?month={Month(month)}"
        });
    }
}
