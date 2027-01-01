using System.Globalization;

namespace EMP.Web.Utility
{
    /// <summary>
    /// Formatting for payslips. Payroll months are Gregorian, but the Arabic UI culture
    /// defaults to the Um Al-Qura calendar, which would turn "January 2027" into a Hijri
    /// month. Keep the user's language and force the Gregorian calendar.
    /// </summary>
    public static class PayslipFormat
    {
        private static CultureInfo GregorianCulture()
        {
            var culture = (CultureInfo)CultureInfo.CurrentUICulture.Clone();
            try
            {
                if (culture.IsNeutralCulture)
                {
                    culture = CultureInfo.CreateSpecificCulture(culture.Name);
                }
                var gregorian = culture.OptionalCalendars.OfType<GregorianCalendar>().FirstOrDefault();
                if (gregorian is not null && culture.DateTimeFormat.Calendar is not GregorianCalendar)
                {
                    culture.DateTimeFormat.Calendar = gregorian;
                }
                return culture;
            }
            catch (Exception)
            {
                return CultureInfo.InvariantCulture;
            }
        }

        public static string Month(DateTime date) => date.ToString("MMMM yyyy", GregorianCulture());

        public static string Date(DateTime date) => date.ToString("dd MMM yyyy", GregorianCulture());

        public static string Amount(decimal value) => value.ToString("N2", CultureInfo.InvariantCulture);
    }
}
