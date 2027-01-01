namespace Emp.Api.Services
{
    /// <summary>
    /// Turns a caught exception into the message a client may see. Exception text can carry
    /// SQL, table and column names, file paths and stack details, so outside Development the
    /// client gets a generic message with a short reference, and the full exception is logged
    /// under that reference for support to look up.
    /// </summary>
    public static class ErrorMessages
    {
        private static bool _showDetails;
        private static ILogger? _logger;

        /// <summary>Called once at startup.</summary>
        public static void Configure(bool showDetails, ILoggerFactory loggerFactory)
        {
            _showDetails = showDetails;
            _logger = loggerFactory.CreateLogger("Emp.Api.HandledErrors");
        }

        public static string From(Exception ex)
        {
            var reference = Guid.NewGuid().ToString("N")[..8];
            _logger?.LogError(ex, "Handled error {Reference}", reference);

            return _showDetails
                ? ex.Message
                : $"An unexpected error occurred (reference {reference}).";
        }
    }
}
