using _404DungeonNotFound.Framework;
using _404DungeonNotFound.Models.Entity;
using _404DungeonNotFound.Models.Internal;
using _404DungeonNotFound.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Scalar.AspNetCore;
using Serilog;
using System.Text;
using System.Text.Json.Serialization;

var builder = WebApplication.CreateBuilder(args);

//Add configuration
builder.Configuration.AddJsonFile($"appsettings.json", optional: true, reloadOnChange: true);
builder.Configuration.AddJsonFile($"appsettings.{builder.Environment.EnvironmentName}.json", optional: true, reloadOnChange: true);

builder.Services.AddControllers();

// Learn more about configuring OpenAPI at https://aka.ms/aspnet/openapi
builder.Services.AddOpenApi();

//Add Log
var lc = new LoggerConfiguration()
    .Enrich.FromLogContext()
    .WriteTo.Console()
    .WriteTo.Logger(l1 =>
        l1.Enrich.FromLogContext()
            .WriteTo.File("Logs/Error.txt", outputTemplate: "{Timestamp:yyyy-MM-dd HH:mm:ss.fff zzz} [{Level:u3}] | ({RequestPath}) [Action: {ActionName}] ==> {Message:lj}{NewLine}{Exception}", shared: true, flushToDiskInterval: TimeSpan.FromDays(7), rollOnFileSizeLimit: true, rollingInterval: RollingInterval.Day)
    );

var loggingLevelSettings = builder.Configuration.GetSection("Logging:LogLevel:Microsoft.AspNetCore").Value;
switch (loggingLevelSettings)
{
    case "Debug":
        lc.MinimumLevel.Debug();
        break;
    case "Information":
        lc.MinimumLevel.Information();
        break;
    case "Warning":
        lc.MinimumLevel.Warning();
        break;
    case "Error":
        lc.MinimumLevel.Error();
        break;
    default:
        lc.MinimumLevel.Warning();
        break;
}
Log.Logger = lc.CreateLogger();
builder.Services.AddSerilog();

//Add HttpClient
builder.Services.AddHttpClient();

string connectionString = builder.Configuration.GetConnectionString("Base");
builder.Services.AddDbContext<ApplicationDbContext>(
                   options =>
                   {
                       options.UseMySql(
                           connectionString,
                           ServerVersion.AutoDetect(connectionString),
                           b => b.MigrationsAssembly(typeof(Program).Assembly.FullName)
                                   .UseQuerySplittingBehavior(QuerySplittingBehavior.SplitQuery)
                           );
                       options.UseQueryTrackingBehavior(QueryTrackingBehavior.NoTracking);
                   },
                   ServiceLifetime.Scoped);

//add identity
builder.Services.AddIdentityCore<ApplicationUser>(options => options.SignIn.RequireConfirmedAccount = true)
    .AddRoles<IdentityRole>()
    .AddEntityFrameworkStores<ApplicationDbContext>();

//support cors
builder.Services.AddCors(options =>
{
    options.AddPolicy(
        "AllowAny",
        x =>
        {
            x.AllowAnyHeader()
            .AllowAnyMethod()
            .SetIsOriginAllowed(isOriginAllowed: _ => true)
            .AllowCredentials();
        });
});

//support json path > 64 and ignore cycle (used when use data object with nested objects)
builder.Services.AddControllers().AddJsonOptions(x =>
{
    x.JsonSerializerOptions.ReferenceHandler = ReferenceHandler.IgnoreCycles;
    x.JsonSerializerOptions.PropertyNameCaseInsensitive = false;
});
builder.Services.AddControllers().AddNewtonsoftJson(x => x.SerializerSettings.ReferenceLoopHandling = Newtonsoft.Json.ReferenceLoopHandling.Ignore);

//Add authorization roles
builder.Services.AddAuthorizationBuilder()
    .AddPolicy(ApplicationDbContext.RoleAdmin, policy =>
    {
        policy.RequireRole(ApplicationDbContext.RoleAdmin);
    })
    .AddPolicy(ApplicationDbContext.RoleUser, policy =>
    {
        policy.RequireRole(ApplicationDbContext.RoleUser);
    });


//Add JWT
var jwtSettings = builder.Configuration.GetSection("JWTSettings");
builder.Services.AddAuthentication(opt =>
{
    opt.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    opt.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
    opt.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer("JWTScheme", options =>
{
    options.TokenValidationParameters = new TokenValidationParameters()
    {
        ValidateIssuer = true,
        ValidateAudience = true,
        ValidateLifetime = true,
        LifetimeValidator = (DateTime? notBefore, DateTime? expires, SecurityToken securityToken,
            TokenValidationParameters validationParameters) =>
        {
            return expires > DateTime.UtcNow;
        },
        ValidateIssuerSigningKey = true,
        SaveSigninToken = true,
        ValidIssuer = jwtSettings.GetSection("validIssuer").Value,
        ValidAudience = jwtSettings.GetSection("validAudience").Value,
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.GetSection("SecurityKey").Value)),
        ClockSkew = TimeSpan.Zero,
    };
});
builder.Services.Configure<JwtSettings>(jwtSettings);

//Add jwt Helper
builder.Services.AddScoped<JWTHelper>();

builder.Services.AddHttpContextAccessor();

//add service to create DM user
builder.Services.AddScoped<UserCreationService>();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();

    // Add Scalar
    app.MapScalarApiReference(options =>
    {
        options.Title = "404DungeonNotFound API";
        options.Theme = ScalarTheme.Default;
        options.Layout = ScalarLayout.Modern;
        options.DarkMode = true;
    });
}

// Attiviamo solo in produzione .....
if (!app.Environment.IsProduction())
{
    app.UseExceptionHandler("/Error");

    //Attiviamo il redirect su HPPTS forzato
    // The default HSTS value is 30 days. You may want to change this for production scenarios, see var builder.
    app.UseHsts();
}

app.UsePathBase("/");

app.UseCors("AllowAny");

app.UseHttpsRedirection();

app.UseAuthentication();
app.UseRouting();
app.UseAuthorization();

app.MapControllers();

//Do Migrations
using (var scope = app.Services.CreateScope())
{
    var services = scope.ServiceProvider;
    var dataContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
    await dataContext.Database.MigrateAsync();

    //Create default user (DM)
    try
    {
        var userCreationService = services.GetRequiredService<UserCreationService>();
        await userCreationService.EnsureDefaultUsersAndRolesAsync();
    }
    catch (Exception ex)
    {
        Console.WriteLine($"Error during default users creation: {ex.Message}", ConsoleColor.Red);
        throw;
    }
}

app.Run();
