using Emp.Api;
using Emp.Api.Data;
using Emp.Api.Middleware;
using Emp.Api.Services;
using Emp.Api.Services.IServices;
using Emp.Models.Models;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Text;
using System.Text.Json;
using System.Reflection;
using Emp.Api.Dtos;

var builder = WebApplication.CreateBuilder(args);

// DbContext
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("Default")));

// Identity — enforce a real password policy for end-users and enable lockout.
// In Development only, the seeded admin/admin account bypasses this (see DbInitializer).
builder.Services.AddIdentity<ApplicationUser, IdentityRole>(options =>
{
    options.Password.RequireDigit = true;
    options.Password.RequireLowercase = true;
    options.Password.RequireUppercase = true;
    options.Password.RequireNonAlphanumeric = true;
    options.Password.RequiredLength = 8;
    options.Password.RequiredUniqueChars = 4;

    options.User.RequireUniqueEmail = true;
    options.User.AllowedUserNameCharacters =
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._@+ ";

    options.Lockout.AllowedForNewUsers = true;
    options.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(15);
    options.Lockout.MaxFailedAccessAttempts = 5;
})
    .AddEntityFrameworkStores<AppDbContext>()
    .AddDefaultTokenProviders();

// JWT options + secret validation
builder.Services.Configure<JwtOptions>(builder.Configuration.GetSection("JwtOptions"));

var jwtSecret = builder.Configuration["JwtOptions:Secret"];
var publicJwtSecrets = new[]
{
    "dev-only-secret-do-not-use-in-production-min-32-chars-long",   // appsettings.Development.json
    "change-this-to-a-32-plus-character-random-secret",             // .env.template placeholder
};
if (string.IsNullOrWhiteSpace(jwtSecret) || jwtSecret.Length < 32
    || (!builder.Environment.IsDevelopment() && publicJwtSecrets.Contains(jwtSecret)))
{
    throw new InvalidOperationException(
        "JwtOptions:Secret is missing or too short (minimum 32 characters). " +
        "Set it via user-secrets, environment variable, or a secrets manager — never in source control.");
}
var key = Encoding.UTF8.GetBytes(jwtSecret);

// Licensing secret: required, and outside Development it must not be one of the values that
// have been committed to this repository (anyone with the source could mint license keys).
var licensingSecret = builder.Configuration["Licensing:Secret"];
var publicLicensingSecrets = new[]
{
    "vS-HRMS-LICENSING-SECRET-CHANGE-IN-PRODUCTION-7f3a",
    "CHANGE-ME-LICENSING-SECRET-0123456789ABCDEF",
    "change-this-licensing-secret-keep-it-private",
    "change-this-to-a-32-plus-character-private-licensing-secret", // .env.template placeholder
};
if (string.IsNullOrWhiteSpace(licensingSecret) || licensingSecret.Length < 32
    || (!builder.Environment.IsDevelopment() && publicLicensingSecrets.Contains(licensingSecret)))
{
    throw new InvalidOperationException(
        "Licensing:Secret is missing, shorter than 32 characters, or a publicly known default. " +
        "Set a private value via environment variable (Licensing__Secret) or a secrets manager.");
}

// Authentication
builder.Services.AddAuthentication(options =>
{
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    // Keep JWT claim names as-is. Without this, "role" → ClaimTypes.Role URI, breaking
    // [Authorize(Roles=...)] which uses RoleClaimType below to look up "role".
    options.MapInboundClaims = false;
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuerSigningKey = true,
        IssuerSigningKey = new SymmetricSecurityKey(key),
        ValidateIssuer = true,
        ValidateAudience = true,
        ValidIssuer = builder.Configuration["JwtOptions:Issuer"],
        ValidAudience = builder.Configuration["JwtOptions:Audience"],
        RoleClaimType = "role",
        NameClaimType = JwtRegisteredClaimNames.Name
    };
});

// Services
builder.Services.AddAutoMapper(typeof(MappingProfile));
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IRoleService, RoleService>();
builder.Services.AddScoped<IJwtTokenGenerator, JwtTokenGenerator>();
builder.Services.AddScoped<ILicenseService, LicenseService>();
builder.Services.AddSingleton<IFileService, FileService>();

// camelCase is already the System.Text.Json default, but clients (the Flutter app especially) bind to
// these names, so pin it rather than leave the wire format to a framework default.
builder.Services.AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.CamelCase;
        options.JsonSerializerOptions.DictionaryKeyPolicy = JsonNamingPolicy.CamelCase;
    });
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.EnableAnnotations();
    var xmlFile = $"{Assembly.GetExecutingAssembly().GetName().Name}.xml";
    var xmlPath = Path.Combine(AppContext.BaseDirectory, xmlFile);
    c.IncludeXmlComments(xmlPath);

    // JWT in Swagger so testers can authorize without a separate tool.
    c.AddSecurityDefinition("Bearer", new Microsoft.OpenApi.Models.OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = Microsoft.OpenApi.Models.SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = Microsoft.OpenApi.Models.ParameterLocation.Header,
        Description = "Enter the JWT token (without the 'Bearer ' prefix)."
    });
    c.AddSecurityRequirement(new Microsoft.OpenApi.Models.OpenApiSecurityRequirement
    {
        {
            new Microsoft.OpenApi.Models.OpenApiSecurityScheme
            {
                Reference = new Microsoft.OpenApi.Models.OpenApiReference
                {
                    Type = Microsoft.OpenApi.Models.ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});

// CORS — driven by config; no more AllowAnyOrigin.
var corsOrigins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>()
                  ?? Array.Empty<string>();
builder.Services.AddCors(options =>
{
    options.AddPolicy("MyPolicy", policy =>
    {
        if (corsOrigins.Length == 0)
        {
            // No origins configured — deny by default rather than opening up.
            policy.WithOrigins("https://localhost").AllowAnyMethod().AllowAnyHeader();
        }
        else
        {
            policy.WithOrigins(corsOrigins)
                  .AllowAnyMethod()
                  .AllowAnyHeader()
                  .AllowCredentials();
        }
    });
});

// Health checks (SQL connectivity covered by EF's CanConnectAsync at runtime is fine for basic /health).
builder.Services.AddHealthChecks()
    .AddDbContextCheck<AppDbContext>("database");

var app = builder.Build();

ErrorMessages.Configure(app.Environment.IsDevelopment(), app.Services.GetRequiredService<ILoggerFactory>());

await DbInitializer.SeedAsync(app.Services, app.Configuration, app.Environment.IsDevelopment());

// Create the 30-day trial on first run.
using (var licenseScope = app.Services.CreateScope())
{
    await licenseScope.ServiceProvider.GetRequiredService<ILicenseService>().EnsureTrialAsync();
}

// Test data: one manager + two employees (each with a login) for every department.
// Idempotent — safe to run on every startup; skips departments already seeded.
if (app.Environment.IsDevelopment())
{
    await DbInitializer.SeedTestEmployeesAsync(app.Services);
}

// Global exception handler must be first.
app.UseMiddleware<ExceptionHandlingMiddleware>();

if (app.Environment.IsDevelopment())
{
    app.UseDeveloperExceptionPage();
    app.UseSwagger();
    app.UseSwaggerUI();
}

// The Web app calls the API over HTTP inside the container network; redirecting to HTTPS
// would break those calls. Only redirect in local development.
if (app.Environment.IsDevelopment())
{
    app.UseHttpsRedirection();
}
app.UseCors("MyPolicy");

app.UseRouting();

// Leave attachments live under wwwroot (the api-uploads volume mounts there), but they are private:
// they were readable by anyone who could reach the API, and enumerable because each file was named
// after its leave id. Serve them only through GET api/Leaves/{id}/attachment, which authorizes the
// caller. This block must stay ahead of UseStaticFiles. Nothing under /uploads is public.
app.Use(async (context, next) =>
{
    if (context.Request.Path.StartsWithSegments("/uploads", StringComparison.OrdinalIgnoreCase))
    {
        context.Response.StatusCode = StatusCodes.Status404NotFound;
        return;
    }
    await next();
});

app.UseStaticFiles();

app.UseAuthentication();
app.UseAuthorization();
app.UseMiddleware<MustChangePasswordMiddleware>();

app.MapControllers();
app.MapHealthChecks("/health");

app.Run();
