using System.Security.Claims;
using Emp.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace Emp.Api.Services
{
    /// <summary>
    /// Record-level access rules for employee data. Role checks alone ([Authorize]) let any
    /// signed-in employee read any other employee's record by changing an id in the URL.
    /// </summary>
    public static class EmployeeAccess
    {
        /// <summary>The caller's employee id from the JWT, or 0 when absent.</summary>
        public static int CallerEmployeeId(ClaimsPrincipal user)
            => int.TryParse(user.FindFirst("EmployeeId")?.Value, out var id) ? id : 0;

        /// <summary>
        /// True for an Admin, the employee themselves, their direct manager, or the manager of
        /// their department or of any department above it (the same tree the team views use).
        /// </summary>
        public static async Task<bool> CanViewEmployeeAsync(AppDbContext db, ClaimsPrincipal user, int employeeId)
        {
            if (user.IsInRole("Admin"))
            {
                return true;
            }

            var caller = CallerEmployeeId(user);
            if (caller == 0)
            {
                return false;
            }
            if (caller == employeeId)
            {
                return true;
            }

            var target = await db.Employees
                .Where(e => e.Id == employeeId)
                .Select(e => new { e.ManagerId, e.DepartmentId })
                .FirstOrDefaultAsync();
            if (target is null)
            {
                return false;
            }
            if (target.ManagerId == caller)
            {
                return true;
            }

            // Walk up the department tree; the visited set guards against a cycle in bad data.
            var visited = new HashSet<int>();
            int? deptId = target.DepartmentId;
            while (deptId.HasValue && visited.Add(deptId.Value))
            {
                var dept = await db.Departments
                    .Where(d => d.Id == deptId.Value)
                    .Select(d => new { d.ManagerId, d.ParentDepartmentId })
                    .FirstOrDefaultAsync();
                if (dept is null)
                {
                    break;
                }
                if (dept.ManagerId == caller)
                {
                    return true;
                }
                deptId = dept.ParentDepartmentId;
            }

            return false;
        }
    }
}
