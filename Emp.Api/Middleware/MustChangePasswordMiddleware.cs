namespace Emp.Api.Middleware
{
    /// <summary>
    /// A token carrying <c>MustChangePassword=true</c> belongs to an account still on an
    /// initial or default password. The Web and mobile clients already pin such users to the
    /// change-password screen, but the API must enforce it too, or anyone holding the default
    /// password could call every endpoint directly. Only the calls needed to change the
    /// password (and the read-only calls the Web layout makes while showing that screen)
    /// are let through.
    /// </summary>
    public class MustChangePasswordMiddleware
    {
        private readonly RequestDelegate _next;

        public MustChangePasswordMiddleware(RequestDelegate next) => _next = next;

        public async Task InvokeAsync(HttpContext context)
        {
            if (context.User.Identity?.IsAuthenticated == true
                && context.User.HasClaim("MustChangePassword", "true")
                && !IsAllowed(context.Request))
            {
                context.Response.StatusCode = StatusCodes.Status403Forbidden;
                await context.Response.WriteAsJsonAsync(new
                {
                    isSuccess = false,
                    result = (object?)null,
                    message = "You must change your password before continuing."
                });
                return;
            }

            await _next(context);
        }

        private static bool IsAllowed(HttpRequest request)
        {
            var path = request.Path;
            if (path.StartsWithSegments("/api/Auth", StringComparison.OrdinalIgnoreCase))
            {
                return true;
            }

            if (!HttpMethods.IsGet(request.Method))
            {
                return false;
            }

            return path.StartsWithSegments("/api/License/status", StringComparison.OrdinalIgnoreCase)
                || path.Equals("/api/Settings", StringComparison.OrdinalIgnoreCase)
                || path.StartsWithSegments("/api/Notifications/mine", StringComparison.OrdinalIgnoreCase);
        }
    }
}
