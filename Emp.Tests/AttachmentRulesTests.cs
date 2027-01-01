using Emp.Api.Services;
using Microsoft.AspNetCore.Http;
using Xunit;

namespace Emp.Tests
{
    public class AttachmentRulesTests
    {
        private static IFormFile File(string name, byte[] content)
            => new FormFile(new MemoryStream(content), 0, content.Length, "Attachment", name);

        private static byte[] WithHeader(byte[] header, int size = 64)
        {
            var bytes = new byte[size];
            header.CopyTo(bytes, 0);
            return bytes;
        }

        [Theory]
        [InlineData("note.pdf", new byte[] { 0x25, 0x50, 0x44, 0x46 })]
        [InlineData("scan.JPG", new byte[] { 0xFF, 0xD8, 0xFF })]
        [InlineData("scan.png", new byte[] { 0x89, 0x50, 0x4E, 0x47 })]
        [InlineData("form.docx", new byte[] { 0x50, 0x4B, 0x03, 0x04 })]
        [InlineData("form.doc", new byte[] { 0xD0, 0xCF, 0x11, 0xE0 })]
        public async Task Accepts_allowed_types_with_matching_content(string name, byte[] header)
        {
            Assert.Null(await AttachmentRules.ValidateAsync(File(name, WithHeader(header))));
        }

        [Theory]
        [InlineData("run.exe")]
        [InlineData("page.html")]
        [InlineData("noextension")]
        public async Task Rejects_disallowed_extensions(string name)
        {
            Assert.NotNull(await AttachmentRules.ValidateAsync(File(name, WithHeader(new byte[] { 0x25, 0x50, 0x44, 0x46 }))));
        }

        [Fact]
        public async Task Rejects_a_renamed_file_whose_content_does_not_match()
        {
            var exeHeader = new byte[] { 0x4D, 0x5A, 0x90, 0x00 }; // "MZ"
            Assert.NotNull(await AttachmentRules.ValidateAsync(File("certificate.pdf", WithHeader(exeHeader))));
        }

        [Fact]
        public async Task Rejects_files_over_the_size_limit()
        {
            var big = WithHeader(new byte[] { 0x25, 0x50, 0x44, 0x46 }, (int)AttachmentRules.MaxBytes + 1);
            Assert.NotNull(await AttachmentRules.ValidateAsync(File("big.pdf", big)));
        }

        [Fact]
        public async Task Rejects_empty_files()
        {
            Assert.NotNull(await AttachmentRules.ValidateAsync(File("empty.pdf", Array.Empty<byte>())));
        }
    }
}
