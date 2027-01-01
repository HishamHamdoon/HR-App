using Emp.Api.Models;
using Emp.Api.Services;
using Emp.Models;
using Xunit;

namespace Emp.Tests
{
    public class PayrollGeneratorTests
    {
        private static Employee EmployeeWithSalary(decimal basic, decimal allowances, decimal deductions) =>
            new Employee
            {
                Id = 1,
                Name = "Test",
                Salary = new Salary
                {
                    Id = 10,
                    BasicSalary = basic,
                    Allowances = allowances,
                    Deductions = deductions
                }
            };

        [Theory]
        [InlineData(5000, 500, 200)]
        [InlineData(1000, 0, 0)]
        [InlineData(8000, 1500, 1000)]
        public void Gross_Minus_Deductions_Equals_Net(decimal basic, decimal allowances, decimal deductions)
        {
            var emp = EmployeeWithSalary(basic, allowances, deductions);

            var payroll = PayrollGenerator.BuildPayroll(emp, new DateTime(2026, 5, 1));

            Assert.Equal(basic + allowances, payroll.GrossSalary);          // gross includes allowances
            Assert.Equal(deductions, payroll.Deductions);                   // real deductions, not 0
            Assert.Equal(payroll.GrossSalary - payroll.Deductions, payroll.NetSalary); // reconciles
            Assert.False(payroll.IsPaid);                                   // not paid at generation
            Assert.Equal(10, payroll.SalaryId);
            Assert.Equal(new DateTime(2026, 5, 1), payroll.SalaryMonth);    // normalized to first of month
        }

        [Theory]
        // hired,       left,         month,        employed?
        [InlineData("2026-05-24", null,         "2026-04-01", false)] // before hire
        [InlineData("2026-05-24", null,         "2026-05-01", true)]  // hired mid-month counts
        [InlineData("2026-05-31", null,         "2026-05-15", true)]  // hired on the last day
        [InlineData("2026-06-01", null,         "2026-05-01", false)] // hired the day after
        [InlineData("2026-05-24", null,         "2027-01-01", true)]  // still employed
        [InlineData("2026-01-01", "2026-08-15", "2026-08-01", true)]  // left mid-month counts
        [InlineData("2026-01-01", "2026-08-01", "2026-08-01", true)]  // left on the first day
        [InlineData("2026-01-01", "2026-07-31", "2026-08-01", false)] // left before the month
        [InlineData("2026-01-01", "2026-08-15", "2026-09-01", false)] // after leaving
        [InlineData("2024-02-29", null,         "2024-02-01", true)]  // leap day, last day of Feb
        public void IsEmployedInMonth_Respects_Hire_And_Leaving_Dates(string hired, string? left, string month, bool expected)
        {
            var result = PayrollGenerator.IsEmployedInMonth(
                DateOnly.Parse(hired),
                left is null ? null : DateOnly.Parse(left),
                DateTime.Parse(month));

            Assert.Equal(expected, result);
        }

        [Fact]
        public void SalaryMonth_Is_Normalized_To_First_Of_Month()
        {
            var emp = EmployeeWithSalary(1000, 0, 0);
            var payroll = PayrollGenerator.BuildPayroll(emp, new DateTime(2026, 5, 23));
            Assert.Equal(new DateTime(2026, 5, 1), payroll.SalaryMonth);
        }
    }
}
