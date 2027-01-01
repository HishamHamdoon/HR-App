using System.Globalization;
using Emp.Web.Models.Dtos;
using EMP.Web.Models.Dtos;
using EMP.Web.Services.IServices;
using EMP.Web.Views.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace EMP.Web.Controllers
{
    /// <summary>
    /// Admin payroll: pick a month, generate its payroll, review every payslip with totals,
    /// and mark payslips paid (one at a time or the whole month).
    /// </summary>
    [Authorize(Roles = "Admin")]
    public class PayrollController : Controller
    {
        private readonly IPayrollService _payrollService;

        public PayrollController(IPayrollService payrollService)
        {
            _payrollService = payrollService;
        }

        /// <param name="month">"yyyy-MM" from the month picker; defaults to the current month.</param>
        public async Task<IActionResult> Index(string? month)
        {
            var selected = ParseMonth(month);
            var model = new PayrollMonthVM { Month = selected };

            var response = await _payrollService.GetByMonthAsync(selected);
            if (response?.IsSuccess == true && response.Result is not null)
            {
                model.Payslips = JsonConvert.DeserializeObject<List<PayrollDto>>(Convert.ToString(response.Result)!)
                                 ?? new List<PayrollDto>();
            }
            else if (response is not null)
            {
                TempData["error"] = response.Message;
            }

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Generate(string month)
        {
            var selected = ParseMonth(month);
            var response = await _payrollService.GenerateAsync(selected);
            Notify(response);
            return RedirectToAction(nameof(Index), new { month = selected.ToString("yyyy-MM", CultureInfo.InvariantCulture) });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> MarkPaid(int id, string month)
        {
            var response = await _payrollService.MarkPaidAsync(id);
            Notify(response);
            return RedirectToAction(nameof(Index), new { month });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> MarkAllPaid(string month)
        {
            var selected = ParseMonth(month);
            var response = await _payrollService.MarkMonthPaidAsync(selected);
            Notify(response);
            return RedirectToAction(nameof(Index), new { month = selected.ToString("yyyy-MM", CultureInfo.InvariantCulture) });
        }

        private void Notify(ResponseDto? response)
        {
            if (response?.IsSuccess == true)
            {
                TempData["success"] = response.Message;
            }
            else
            {
                TempData["error"] = response?.Message ?? "The payroll request failed.";
            }
        }

        private static DateTime ParseMonth(string? month)
        {
            if (!string.IsNullOrWhiteSpace(month)
                && DateTime.TryParseExact(month, "yyyy-MM", CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsed))
            {
                return new DateTime(parsed.Year, parsed.Month, 1);
            }
            var now = DateTime.Today;
            return new DateTime(now.Year, now.Month, 1);
        }
    }
}
