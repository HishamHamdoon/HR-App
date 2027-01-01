using Emp.Api.Services;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.FileProviders;
using Xunit;

namespace Emp.Tests
{
    public class UploadPathsTests
    {
        private sealed class Env : IWebHostEnvironment
        {
            public string WebRootPath { get; set; } = null!;
            public IFileProvider WebRootFileProvider { get; set; } = new NullFileProvider();
            public string ApplicationName { get; set; } = "Emp.Api";
            public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
            public string ContentRootPath { get; set; } = null!;
            public string EnvironmentName { get; set; } = "Development";
        }

        [Fact]
        public void Uses_WebRootPath_when_set()
        {
            var env = new Env { WebRootPath = Path.Combine("srv", "app", "wwwroot"), ContentRootPath = Path.Combine("srv", "app") };

            Assert.Equal(Path.Combine("srv", "app", "wwwroot"), UploadPaths.WebRoot(env));
            Assert.Equal(Path.Combine("srv", "app", "wwwroot", "uploads", "leaves"), UploadPaths.LeaveAttachments(env));
        }

        [Fact]
        public void Falls_back_to_content_root_wwwroot_when_the_folder_did_not_exist_at_startup()
        {
            // ASP.NET leaves WebRootPath null when wwwroot is missing; Path.Combine(null, ...) threw.
            var env = new Env { WebRootPath = null!, ContentRootPath = Path.Combine("srv", "app") };

            Assert.Equal(Path.Combine("srv", "app", "wwwroot", "uploads", "leaves"), UploadPaths.LeaveAttachments(env));
        }
    }
}
