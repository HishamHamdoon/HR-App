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

    /// <summary>The admin Payroll page: every payslip of one month plus its totals.</summary>
    public class PayrollMonthVM
    {
        public DateTime Month { get; set; }
        public List<PayrollDto> Payslips { get; set; } = new();

        public int PaidCount => Payslips.Count(p => p.IsPaid);
        public int UnpaidCount => Payslips.Count(p => !p.IsPaid);
        public decimal TotalGross => Payslips.Sum(p => p.GrossSalary);
        public decimal TotalDeductions => Payslips.Sum(p => p.Deductions);
        public decimal TotalNet => Payslips.Sum(p => p.NetSalary);
        public decimal UnpaidNet => Payslips.Where(p => !p.IsPaid).Sum(p => p.NetSalary);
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
