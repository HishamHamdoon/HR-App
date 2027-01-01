using Emp.Api.Models;
using Emp.Api.Services;
using Emp.Models.Models;
using Xunit;

namespace Emp.Tests
{
    public class AccountStatusTests
    {
        [Fact]
        public void Active_employee_can_sign_in()
        {
            var user = new ApplicationUser { Employee = new Employee { IsActive = true } };
            Assert.True(AuthService.IsAccountActive(user));
        }

        [Fact]
        public void Deactivated_employee_cannot_sign_in()
        {
            var user = new ApplicationUser { Employee = new Employee { IsActive = false } };
            Assert.False(AuthService.IsAccountActive(user));
        }

        [Fact]
        public void Account_without_a_loaded_employee_is_not_blocked_by_this_rule()
        {
            Assert.True(AuthService.IsAccountActive(new ApplicationUser()));
        }
    }
}
