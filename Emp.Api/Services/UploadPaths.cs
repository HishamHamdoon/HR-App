namespace Emp.Api.Services
{
    /// <summary>
    /// Where uploaded files live. <see cref="IWebHostEnvironment.WebRootPath"/> is null when the
    /// wwwroot folder does not exist at startup (a fresh checkout or a publish with no static
    /// files), and every Path.Combine on it then threw. Uploads fall back to
    /// &lt;ContentRoot&gt;/wwwroot, which is where ASP.NET would have put WebRootPath anyway.
    /// </summary>
    public static class UploadPaths
    {
        public static string WebRoot(IWebHostEnvironment env)
            => !string.IsNullOrEmpty(env.WebRootPath)
                ? env.WebRootPath
                : Path.Combine(env.ContentRootPath, "wwwroot");

        /// <summary>The folder that holds leave attachments (wwwroot/uploads/leaves).</summary>
        public static string LeaveAttachments(IWebHostEnvironment env)
            => Path.Combine(WebRoot(env), "uploads", "leaves");
    }
}
