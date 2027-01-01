using Emp.Api.Models;
using Emp.Models.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace Emp.Api.Data
{
    public static class DbInitializer
    {
        public const string AdminRole = "Admin";
        public const string EmployeeRole = "Employee";

        // Default password applied to newly-registered employees when none is supplied.
        public const string DefaultUserPassword = "P@ssw0rd";

        public const string AdminUserName = "admin";
        public const string AdminEmail = "admin@admin.com";

        // Development-only fallback for the seeded admin. Outside Development the first
        // install must supply Seed:AdminPassword (env: Seed__AdminPassword), which has to
        // satisfy the password policy; the admin is then forced to change it at first login.
        public const string DevAdminPassword = "admin";
        public const string AdminPasswordConfigKey = "Seed:AdminPassword";

        public static async Task SeedAsync(IServiceProvider services, IConfiguration configuration, bool isDevelopment)
        {
            using var scope = services.CreateScope();
            var sp = scope.ServiceProvider;
            var logger = sp.GetRequiredService<ILoggerFactory>().CreateLogger(typeof(DbInitializer));

            var context = sp.GetRequiredService<AppDbContext>();
            var userManager = sp.GetRequiredService<UserManager<ApplicationUser>>();
            var roleManager = sp.GetRequiredService<RoleManager<IdentityRole>>();

            await context.Database.MigrateAsync();

            // Rows created before LeavingDate became nullable hold the 0001-01-01 sentinel.
            // Normalise those to NULL ("still employed").
            await context.Database.ExecuteSqlRawAsync(
                "UPDATE Employees SET LeavingDate = NULL WHERE LeavingDate IS NOT NULL AND LeavingDate <= '0001-01-02'");

            // Leave.FilePath used to hold an absolute URL built from the request host (so a leave filed
            // on localhost stored a localhost URL no other client could resolve), and a placeholder
            // string when there was no attachment. Both become a relative path / NULL.
            await context.Database.ExecuteSqlRawAsync(
                "UPDATE Leaves SET FilePath = NULL WHERE FilePath IS NULL OR FilePath NOT LIKE '%/uploads/leaves/%'");
            await context.Database.ExecuteSqlRawAsync(
                "UPDATE Leaves SET FilePath = SUBSTRING(FilePath, CHARINDEX('/uploads/leaves/', FilePath), LEN(FilePath)) " +
                "WHERE FilePath LIKE '%/uploads/leaves/%' AND FilePath NOT LIKE '/uploads/leaves/%'");

            foreach (var role in new[] { AdminRole, EmployeeRole })
            {
                if (!await roleManager.RoleExistsAsync(role))
                {
                    await roleManager.CreateAsync(new IdentityRole(role));
                }
            }

            var existingAdmin = await userManager.FindByNameAsync(AdminUserName);
            if (existingAdmin is not null)
            {
                // Installs seeded before this change still carry admin/admin. Outside Development,
                // force that account through the change-password screen before it can do anything.
                if (!isDevelopment
                    && !existingAdmin.MustChangePassword
                    && await userManager.CheckPasswordAsync(existingAdmin, DevAdminPassword))
                {
                    existingAdmin.MustChangePassword = true;
                    await userManager.UpdateAsync(existingAdmin);
                    logger.LogWarning("The '{User}' account still uses the default password; it must be changed at next login.", AdminUserName);
                }
                return;
            }

            var configuredPassword = configuration[AdminPasswordConfigKey];
            if (string.IsNullOrWhiteSpace(configuredPassword) && !isDevelopment)
            {
                throw new InvalidOperationException(
                    $"No admin account exists yet and '{AdminPasswordConfigKey}' is not set. " +
                    "Set it (environment variable Seed__AdminPassword) to a strong initial password for the first start.");
            }

            var country = await context.Countries.FirstOrDefaultAsync();
            if (country is null)
            {
                country = new Country { Name = "System", Code = "SYS" };
                context.Countries.Add(country);
                await context.SaveChangesAsync();
            }

            var department = await context.Departments.FirstOrDefaultAsync();
            if (department is null)
            {
                department = new Department { Name = "System" };
                context.Departments.Add(department);
                await context.SaveChangesAsync();
            }

            var jobTitle = await context.JobTitles.FirstOrDefaultAsync();
            if (jobTitle is null)
            {
                jobTitle = new JobTitle { Title = "Super Admin", MainSalary = 0 };
                context.JobTitles.Add(jobTitle);
                await context.SaveChangesAsync();
            }

            var adminEmployee = await context.Employees.FirstOrDefaultAsync(e => e.Email == AdminEmail);
            if (adminEmployee is null)
            {
                adminEmployee = new Employee
                {
                    Name = "Super Admin",
                    Email = AdminEmail,
                    Phone = "0000000000",
                    IsActive = true,
                    BirthDate = new DateOnly(1990, 1, 1),
                    HireDate = DateOnly.FromDateTime(DateTime.UtcNow),
                    CountryId = country.Id,
                    DepartmentId = department.Id,
                    JobTitleId = jobTitle.Id,
                };
                context.Employees.Add(adminEmployee);
                await context.SaveChangesAsync();
            }

            var adminUser = new ApplicationUser
            {
                UserName = AdminUserName,
                Email = AdminEmail,
                EmailConfirmed = true,
                PhoneNumber = "0000000000",
                EmployeeId = adminEmployee.Id,
            };

            IdentityResult createResult;
            if (string.IsNullOrWhiteSpace(configuredPassword))
            {
                // Development only (guarded above): hash directly so the convenient admin/admin
                // test login bypasses the password policy.
                var hasher = sp.GetRequiredService<IPasswordHasher<ApplicationUser>>();
                adminUser.PasswordHash = hasher.HashPassword(adminUser, DevAdminPassword);
                createResult = await userManager.CreateAsync(adminUser);
            }
            else
            {
                // A supplied password goes through the normal policy and is single-use.
                adminUser.MustChangePassword = true;
                createResult = await userManager.CreateAsync(adminUser, configuredPassword);
            }

            if (!createResult.Succeeded)
            {
                var errors = string.Join("; ", createResult.Errors.Select(e => e.Description));
                throw new InvalidOperationException($"Failed to seed admin user: {errors}");
            }

            await userManager.AddToRoleAsync(adminUser, AdminRole);
        }

        /// <summary>
        /// Seeds test staff for every department: one manager (set as the department's
        /// manager if none exists) plus two regular employees, each with a login account
        /// (Employee role, password <see cref="DefaultUserPassword"/>). Idempotent: a
        /// department whose manager login already exists is skipped.
        /// </summary>
        public static async Task SeedTestEmployeesAsync(IServiceProvider services)
        {
            using var scope = services.CreateScope();
            var sp = scope.ServiceProvider;

            var context = sp.GetRequiredService<AppDbContext>();
            var userManager = sp.GetRequiredService<UserManager<ApplicationUser>>();

            var departments = await context.Departments.ToListAsync();
            if (departments.Count == 0)
            {
                return;
            }

            var country = await context.Countries.FirstOrDefaultAsync();
            if (country is null)
            {
                country = new Country { Name = "Testland", Code = "TST" };
                context.Countries.Add(country);
                await context.SaveChangesAsync();
            }

            var jobTitle = await context.JobTitles.FirstOrDefaultAsync();
            if (jobTitle is null)
            {
                jobTitle = new JobTitle { Title = "Staff", MainSalary = 1000 };
                context.JobTitles.Add(jobTitle);
                await context.SaveChangesAsync();
            }

            foreach (var dept in departments)
            {
                var managerEmail = $"mgr.dept{dept.Id}@test.com";

                // Treat the manager login as the marker for "this department is already seeded".
                if (await userManager.FindByNameAsync(managerEmail) is not null)
                {
                    continue;
                }

                var manager = new Employee
                {
                    Name = $"{dept.Name} Manager",
                    Email = managerEmail,
                    Phone = "0100000000",
                    IsActive = true,
                    BirthDate = new DateOnly(1985, 1, 1),
                    HireDate = DateOnly.FromDateTime(DateTime.UtcNow),
                    CountryId = country.Id,
                    DepartmentId = dept.Id,
                    JobTitleId = jobTitle.Id,
                };
                context.Employees.Add(manager);
                await context.SaveChangesAsync();

                await CreateLoginAsync(userManager, manager);

                // Make this employee the department's manager if one isn't set yet.
                if (dept.ManagerId is null)
                {
                    dept.ManagerId = manager.Id;
                    await context.SaveChangesAsync();
                }

                for (var n = 1; n <= 2; n++)
                {
                    var employee = new Employee
                    {
                        Name = $"{dept.Name} Employee {n}",
                        Email = $"emp.dept{dept.Id}.{n}@test.com",
                        Phone = "0100000000",
                        IsActive = true,
                        BirthDate = new DateOnly(1995, 1, 1),
                        HireDate = DateOnly.FromDateTime(DateTime.UtcNow),
                        CountryId = country.Id,
                        DepartmentId = dept.Id,
                        JobTitleId = jobTitle.Id,
                        ManagerId = dept.ManagerId,
                    };
                    context.Employees.Add(employee);
                    await context.SaveChangesAsync();

                    await CreateLoginAsync(userManager, employee);
                }
            }
        }

        private static async Task CreateLoginAsync(UserManager<ApplicationUser> userManager, Employee employee)
        {
            var user = new ApplicationUser
            {
                UserName = employee.Email,
                Email = employee.Email,
                EmailConfirmed = true,
                PhoneNumber = employee.Phone,
                EmployeeId = employee.Id,
            };

            var result = await userManager.CreateAsync(user, DefaultUserPassword);
            if (result.Succeeded)
            {
                await userManager.AddToRoleAsync(user, EmployeeRole);
            }
        }
    }
}
