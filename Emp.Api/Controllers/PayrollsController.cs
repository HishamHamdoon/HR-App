using AutoMapper;
using Emp.Api.Data;
using Emp.Api.Dtos.Employee;
using Emp.Api.Dtos;
using Emp.Models.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Emp.Api.Controllers
{
    // Base policy is any authenticated user; every admin action re-asserts the Admin role,
    // and only the self-service "mine" action is open to any employee.
    [Authorize]
    [Route("api/[controller]")]
    [ApiController]
    public class PayrollsController : ControllerBase
    {
        private readonly AppDbContext _dbContext;
        private readonly ResponseDto _response;
        private readonly IMapper _mapper;

        private readonly List<EmployeeDto> _employees;

        public PayrollsController(AppDbContext dbContext, IMapper mapper)
        {
            _dbContext = dbContext;
            _mapper = mapper;
            _employees = new List<EmployeeDto>();

        }

        [Authorize(Roles = "Admin")]
        [HttpPost("generate-monthly-payroll")]
        public async Task<ResponseDto> GenerateMonthlyPayroll(DateTime forMonth)
        {
            var response = new ResponseDto();
            try
            {
                var created = await Services.PayrollGenerator.GenerateForMonthAsync(_dbContext, forMonth);
                response.IsSuccess = true;
                response.Result = new { Created = created, Month = new DateTime(forMonth.Year, forMonth.Month, 1) };
                response.Message = created == 0
                    ? "No new payroll records: payroll was already generated for this month, or no employee with a salary was employed in it."
                    : $"Generated {created} payroll record(s).";
            }
            catch (Exception ex)
            {
                response.IsSuccess = false;
                response.Result = null;
                response.Message = Emp.Api.Services.ErrorMessages.From(ex);
            }
            return response;
        }
        [Authorize(Roles = "Admin")]
        [HttpPost]
        public async Task<bool> PaySalary(int payrollId)
        {
            var payroll = await _dbContext.Payrolls.FindAsync(payrollId);
            if (payroll == null) return false;

            payroll.IsPaid = true;
            await _dbContext.SaveChangesAsync();
            return true;
        }
        /// <summary>All payslips for one month (any day in the month), ordered by employee name.</summary>
        [Authorize(Roles = "Admin")]
        [HttpGet("by-month")]
        public async Task<ResponseDto> GetByMonth(DateTime month)
        {
            var response = new ResponseDto();
            try
            {
                var firstDay = new DateTime(month.Year, month.Month, 1);
                response.Result = await _dbContext.Payrolls
                    .Where(p => p.SalaryMonth == firstDay)
                    .OrderBy(p => p.Employee.Name)
                    .Select(p => new PayrollDto
                    {
                        Id = p.Id,
                        EmployeeId = p.EmployeeId,
                        EmployeeName = p.Employee != null ? p.Employee.Name : string.Empty,
                        DepartmentName = p.Employee != null && p.Employee.Department != null ? p.Employee.Department.Name : null,
                        GrossSalary = p.GrossSalary,
                        Deductions = p.Deductions,
                        NetSalary = p.NetSalary,
                        SalaryMonth = p.SalaryMonth,
                        IsPaid = p.IsPaid,
                        GeneratedAt = p.GeneratedAt
                    })
                    .ToListAsync();
                response.IsSuccess = true;
                response.Message = string.Empty;
            }
            catch (Exception ex)
            {
                response.IsSuccess = false;
                response.Message = Emp.Api.Services.ErrorMessages.From(ex);
            }
            return response;
        }

        /// <summary>Marks one payslip as paid. Idempotent.</summary>
        [Authorize(Roles = "Admin")]
        [HttpPost("{id:int}/mark-paid")]
        public async Task<ResponseDto> MarkPaid(int id)
        {
            var payroll = await _dbContext.Payrolls.FindAsync(id);
            if (payroll is null)
            {
                Response.StatusCode = StatusCodes.Status404NotFound;
                return new ResponseDto { IsSuccess = false, Message = "Payslip not found." };
            }

            payroll.IsPaid = true;
            await _dbContext.SaveChangesAsync();
            return new ResponseDto { IsSuccess = true, Result = 1, Message = "Payslip marked as paid." };
        }

        /// <summary>Marks every unpaid payslip of a month as paid; returns how many changed.</summary>
        [Authorize(Roles = "Admin")]
        [HttpPost("mark-month-paid")]
        public async Task<ResponseDto> MarkMonthPaid(DateTime month)
        {
            var firstDay = new DateTime(month.Year, month.Month, 1);
            var unpaid = await _dbContext.Payrolls
                .Where(p => p.SalaryMonth == firstDay && !p.IsPaid)
                .ToListAsync();

            unpaid.ForEach(p => p.IsPaid = true);
            await _dbContext.SaveChangesAsync();
            return new ResponseDto
            {
                IsSuccess = true,
                Result = unpaid.Count,
                Message = unpaid.Count == 0 ? "Nothing to mark: every payslip this month is already paid." : $"{unpaid.Count} payslip(s) marked as paid."
            };
        }

        [Authorize(Roles = "Admin")]
        [HttpGet("current-month-payrolls")]
        public async Task<ResponseDto> GetCurrentMonthPayrolls()
        {
            var response = new ResponseDto();
            try
            {
                var now = DateTime.UtcNow;
                var firstDayOfMonth = new DateTime(now.Year, now.Month, 1);

                var payrolls = await _dbContext.Payrolls
                    .Include(p => p.Employee) // to get employee details
                    .Where(p => p.SalaryMonth == firstDayOfMonth) // was commented out: returned every month
                    .Select(p => new PayrollDto
                    {
                        Id = p.Id,
                        EmployeeId = p.EmployeeId,
                        EmployeeName = p.Employee != null ? p.Employee.Name : string.Empty,
                        GrossSalary = p.GrossSalary,
                        Deductions = p.Deductions,
                        NetSalary = p.NetSalary,
                        SalaryMonth = p.SalaryMonth,
                        IsPaid = p.IsPaid,
                        GeneratedAt = p.GeneratedAt
                    })
                    .ToListAsync();

                response.Result = payrolls;
                response.IsSuccess = true;
                response.Message = "";
            }
            catch (Exception ex)
            {
                response.Result = null;
                response.IsSuccess = false;
                response.Message = Emp.Api.Services.ErrorMessages.From(ex);
            }

            return response;
        }

        /// <summary>
        /// The signed-in employee's own payroll history (self-service), newest first.
        /// Returns an empty list when none have been generated.
        /// </summary>
        [Authorize]
        [HttpGet("mine")]
        public async Task<ResponseDto> GetMyPayrolls()
        {
            var response = new ResponseDto();
            int.TryParse(User.FindFirst("EmployeeId")?.Value, out var employeeId);
            if (employeeId == 0)
            {
                response.IsSuccess = false;
                response.Message = "No employee is associated with this account.";
                return response;
            }

            var payrolls = await _dbContext.Payrolls
                .Where(p => p.EmployeeId == employeeId)
                .OrderByDescending(p => p.SalaryMonth)
                .Select(p => new PayrollDto
                {
                    Id = p.Id,
                    EmployeeId = p.EmployeeId,
                    EmployeeName = p.Employee != null ? p.Employee.Name : string.Empty,
                    GrossSalary = p.GrossSalary,
                    Deductions = p.Deductions,
                    NetSalary = p.NetSalary,
                    SalaryMonth = p.SalaryMonth,
                    IsPaid = p.IsPaid,
                    GeneratedAt = p.GeneratedAt
                })
                .ToListAsync();

            response.Result = payrolls;
            response.IsSuccess = true;
            response.Message = "";
            return response;
        }

    }
}
