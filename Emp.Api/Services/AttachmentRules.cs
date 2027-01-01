namespace Emp.Api.Services
{
    /// <summary>
    /// What a leave attachment may be. Uploads were stored with no type or size check, so any
    /// file (scripts, executables, huge payloads) could be written to the server's disk.
    /// </summary>
    public static class AttachmentRules
    {
        public const long MaxBytes = 5 * 1024 * 1024; // 5 MB

        public static readonly IReadOnlySet<string> AllowedExtensions =
            new HashSet<string>(StringComparer.OrdinalIgnoreCase) { ".pdf", ".jpg", ".jpeg", ".png", ".doc", ".docx" };

        // Leading bytes of each allowed format, so a renamed file can't pass on its extension alone.
        private static readonly byte[] Pdf = { 0x25, 0x50, 0x44, 0x46 };             // %PDF
        private static readonly byte[] Jpeg = { 0xFF, 0xD8, 0xFF };
        private static readonly byte[] Png = { 0x89, 0x50, 0x4E, 0x47 };
        private static readonly byte[] Zip = { 0x50, 0x4B, 0x03, 0x04 };             // .docx
        private static readonly byte[] Ole = { 0xD0, 0xCF, 0x11, 0xE0 };             // .doc

        /// <summary>Returns an error message, or null when the file is acceptable.</summary>
        public static async Task<string?> ValidateAsync(IFormFile file)
        {
            if (file.Length == 0)
            {
                return "The attachment is empty.";
            }
            if (file.Length > MaxBytes)
            {
                return $"The attachment is larger than {MaxBytes / (1024 * 1024)} MB.";
            }

            var ext = Path.GetExtension(file.FileName);
            if (string.IsNullOrEmpty(ext) || !AllowedExtensions.Contains(ext))
            {
                return "Attachments must be PDF, JPG, PNG, DOC or DOCX files.";
            }

            var header = new byte[8];
            await using (var stream = file.OpenReadStream())
            {
                var read = await stream.ReadAsync(header.AsMemory(0, header.Length));
                if (read < 4)
                {
                    return "The attachment is not a valid file.";
                }
            }

            var expected = ext.ToLowerInvariant() switch
            {
                ".pdf" => Pdf,
                ".jpg" or ".jpeg" => Jpeg,
                ".png" => Png,
                ".docx" => Zip,
                ".doc" => Ole,
                _ => null
            };
            if (expected is null || !header.AsSpan(0, expected.Length).SequenceEqual(expected))
            {
                return "The attachment's content does not match its file type.";
            }

            return null;
        }
    }
}
