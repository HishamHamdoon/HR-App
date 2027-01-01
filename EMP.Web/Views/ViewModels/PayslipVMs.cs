using EMP.Web.Models.Dtos;

namespace EMP.Web.Views.ViewModels
{
    /// <summary>The "My Payslips" page: the current salary breakdown plus payslip history.</summary>
    public class MyPayslipsVM
    {
        public SalaryDto? CurrentSalary { get; set; }
        public List<PayrollDto> Payslips { get; set; } = new();

        /// <summary>Shown instead of the salary card when none is configured or the API failed.</summary>
        public string? Notice { get; set; }
    }

    /// <summary>One printable payslip.</summary>
    public class PayslipVM
    {
        public PayrollDto Payslip { get; set; } = new();
        public SalaryDto? Salary { get; set; }
        public CompanySettingsDto Company { get; set; } = new();
        public string EmployeeName { get; set; } = string.Empty;
    }
}
