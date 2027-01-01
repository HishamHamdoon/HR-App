using EMP.Web.Models.Dtos;
using EMP.Web.Services.IServices;
using EMP.Web.Views.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace EMP.Web.Controllers
{
    /// <summary>
    /// "My Payslips": any signed-in user sees only their own salary and payslips. The data
    /// comes from the API's /mine endpoints, which scope everything to the caller's token,
    /// so a payslip id in the URL can never show someone else's payslip.
    /// </summary>
    [Authorize]
    public class PayslipsController : Controller
    {
        private readonly ISalaryService _salaryService;
        private readonly ISettingsService _settingsService;

        public PayslipsController(ISalaryService salaryService, ISettingsService settingsService)
        {
            _salaryService = salaryService;
            _settingsService = settingsService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new MyPayslipsVM();

            var salaryResponse = await _salaryService.GetMySalaryAsync();
            if (salaryResponse?.IsSuccess == true && salaryResponse.Result is not null)
            {
                model.CurrentSalary = JsonConvert.DeserializeObject<SalaryDto>(Convert.ToString(salaryResponse.Result)!);
            }
            else if (salaryResponse?.IsSuccess != true)
            {
                // A real failure (not just "no salary configured", which is a success with no result).
                model.Notice = salaryResponse?.Message;
            }

            model.Payslips = await LoadPayslipsAsync();
            return View(model);
        }

        public async Task<IActionResult> Details(int id)
        {
            var payslip = (await LoadPayslipsAsync()).FirstOrDefault(p => p.Id == id);
            if (payslip is null)
            {
                TempData["error"] = "Payslip not found.";
                return RedirectToAction(nameof(Index));
            }

            SalaryDto? salary = null;
            var salaryResponse = await _salaryService.GetMySalaryAsync();
            if (salaryResponse?.IsSuccess == true && salaryResponse.Result is not null)
            {
                salary = JsonConvert.DeserializeObject<SalaryDto>(Convert.ToString(salaryResponse.Result)!);
            }

            return View(new PayslipVM
            {
                Payslip = payslip,
                Salary = salary,
                Company = await _settingsService.GetSettingsAsync(),
                EmployeeName = string.IsNullOrWhiteSpace(payslip.EmployeeName)
                    ? User.Identity?.Name ?? string.Empty
                    : payslip.EmployeeName
            });
        }

        private async Task<List<PayrollDto>> LoadPayslipsAsync()
        {
            var response = await _salaryService.GetMyPayrollsAsync();
            if (response?.IsSuccess == true && response.Result is not null)
            {
                return JsonConvert.DeserializeObject<List<PayrollDto>>(Convert.ToString(response.Result)!)
                       ?? new List<PayrollDto>();
            }
            return new List<PayrollDto>();
        }
    }
}
