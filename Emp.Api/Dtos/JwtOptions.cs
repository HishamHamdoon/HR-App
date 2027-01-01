namespace Emp.Api.Dtos
{
    public class JwtOptions
    {
        public  string Secret { get; set; }
        public string Issuer { get; set; }
        public string Audience { get; set; }

        /// <summary>
        /// Access-token lifetime. Mobile renews silently with refresh tokens; the Web console has no
        /// refresh flow yet, so this is also the longest a Web sign-in lasts. Was a fixed 7 days.
        /// </summary>
        public int AccessTokenMinutes { get; set; } = 480;


    }
}
