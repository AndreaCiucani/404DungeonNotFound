using _404DungeonNotFound.Framework;
using _404DungeonNotFound.Models.DTO;
using _404DungeonNotFound.Models.Entity;
using _404DungeonNotFound.Models.Internal;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using System.Data;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;

namespace _404DungeonNotFound.Controllers;

[ApiController]
[Route(ApiRoutes.BaseController)]
[Authorize(AuthenticationSchemes = "JWTScheme")]
public class AccountController : ControllerBase
{
    private readonly ApplicationDbContext _ctx;
    private readonly JwtSettings _jwtSettings;
    private readonly ILogger<AccountController> _logger;
    protected readonly UserManager<ApplicationUser> _userManager;
    private readonly IHttpContextAccessor _httpContextAccessor;
    private JWTHelper _jwtHelper;

    public AccountController(ApplicationDbContext ctx, IOptions<JwtSettings> jwtSettings, ILogger<AccountController> logger, UserManager<ApplicationUser> userManager, IHttpContextAccessor httpContextAccessor, JWTHelper jwtHelper)
    {
        _ctx = ctx;
        _jwtSettings = jwtSettings.Value;
        _userManager = userManager;
        _httpContextAccessor = httpContextAccessor;
        _logger = logger;
        _jwtHelper = jwtHelper;
    }

    /// <summary>
    /// User registration for APP (only appuser role is allowed)
    /// </summary>
    /// <param name="Registration">Registration info</param>
    /// <returns>User registration informations</returns>
    [AllowAnonymous]
    [HttpPost("Registration")]
    public async Task<IActionResult> RegisterUser([FromBody] UserForRegistrationDTO Registration)
    {
        return await DoRegistration(Registration, ApplicationDbContext.RoleUser);
    }
    /// <summary>
    /// User registration for admin panel (only admin role is allowed)
    /// </summary>
    /// <param name="Registration">Registration info</param>
    /// <returns>User registration informations</returns>

    [AllowAnonymous]
    [HttpPost("AdminRegistration")]
    public async Task<IActionResult> AdminRegisterUser([FromBody] UserForRegistrationDTO Registration)
    {
        return await DoRegistration(Registration, ApplicationDbContext.RoleAdmin);
    }

    [NonAction]
    private async Task<IActionResult> DoRegistration(UserForRegistrationDTO Registration, string role)
    {
        if (Registration == null || !ModelState.IsValid)
            return BadRequest(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.RegisterUserError, message = "Invalid Model State", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        //check if Terms of Srevices are accepted
        if (!Registration.AcceptTOS)
            return BadRequest(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.RegisterUserError, message = "TOS not accepted", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        if (string.IsNullOrEmpty(Registration.Password))
            return BadRequest(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.RegisterUserError, message = "Invalid Model State", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        if (_ctx.Users.AsNoTracking().Any(x => x.Email == Registration.Email))
            return BadRequest(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.RegisterUserError, message = "Mail Already Registered", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        IdentityResult? result = null;
        ApplicationUser newUser = new();
        try
        {
            newUser = new()
            {
                Email = Registration.Email,
                FirstName = Registration.FirstName,
                LastName = Registration.LastName,
                isActive = true,
                PhoneNumber = Registration.PhoneNumber,
                UserName = Registration.Email,
                Role = role,
                TOSAccepted = Registration.AcceptTOS,
                TOSAcceptedAt = DateTime.UtcNow,
                Address = Registration.Address,
                City = Registration.City,
                PostalCode = Registration.PostalCode,
                BirthDate = DateTime.SpecifyKind(Registration.BirthDate ?? DateTime.UtcNow, DateTimeKind.Utc),
                IsDeleted = false,
                IsDM = false,
                CreatedAt = DateTime.UtcNow,
                LastChangeAt = DateTime.UtcNow
            };
            result = await _userManager.CreateAsync(newUser, Registration.Password);
            if (!result.Succeeded)
            {
                var errors = result.Errors.Select(e => e.Description).FirstOrDefault();
                return BadRequest(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.RegisterUserError, message = errors, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });
            }
            await _userManager.AddToRoleAsync(newUser, role);
        }
        catch (Exception ex)
        {
            _logger.LogError($"RegisterUser: {ex.Message}");
            return BadRequest(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.RegisterUserError, message = ex.Message, stackTrace = ex.StackTrace, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        }

        var user = await _userManager.FindByEmailAsync(newUser.Email);
        GetUserDTO CurrentUser = new()
        {
            Id = user != null ? user.Id : "Error",
            Email = newUser.Email,
            FirstName = newUser.FirstName,
            LastName = newUser.LastName,
            PhoneNumber = newUser.PhoneNumber,
            Role = newUser.Role,
            TOSAccepted = newUser.TOSAccepted,
            TOSAcceptedAt = newUser.TOSAcceptedAt,
            Address = newUser.Address,
            BirthDate = newUser.BirthDate,
            PostalCode = newUser.PostalCode,
            City = newUser.City
        };
        return Ok(new ApiBaseResponseEntityDto<GetUserDTO>() { Data = CurrentUser });
    }

    /// <summary>
    /// Admin login (only admin role is allowed)
    /// </summary>
    /// <param name="userForAuthentication">email and password for login</param>
    /// <returns>user info, token and refresh token</returns>
    [HttpPost("AdminLogin")]
    [Produces("application/json")]
    [Consumes("application/json")]
    [AllowAnonymous]
    public async Task<IActionResult> AdminLogin([FromBody] UserForAuthenticationDTO userForAuthentication)
    {
        return await DoLogin(userForAuthentication, ApplicationDbContext.RoleAdmin);
    }

    /// <summary>
    /// User login (only appuser role is allowed)
    /// </summary>
    /// <param name="userForAuthentication">email and password for login</param>
    /// <returns>user info, token and refresh token</returns>
    [HttpPost("Login")]
    [Produces("application/json")]
    [Consumes("application/json")]
    [AllowAnonymous]
    public async Task<IActionResult> Login([FromBody] UserForAuthenticationDTO userForAuthentication)
    {
        return await DoLogin(userForAuthentication, ApplicationDbContext.RoleUser);
    }

    [NonAction]
    private async Task<IActionResult> DoLogin(UserForAuthenticationDTO userForAuthentication, string role)
    {
        var user = await _userManager.FindByEmailAsync(userForAuthentication.Email);
        if (user == null)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Not Authorized", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        var result = await _userManager.CheckPasswordAsync(user, userForAuthentication.Password);
        if (!result)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Not Authorized", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        //Check if user is active and not deleted
        if (!user.isActive || user.IsDeleted)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "User not active or deleted", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        try
        {
            var roles = await _userManager.GetRolesAsync(user);
            var userRole = roles.FirstOrDefault() ?? ApplicationDbContext.RoleUser;
            if (userRole != role)
                return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Not Authorized", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

            //generate token
            user.Role = role;
            var (token, refreshToken) = await _jwtHelper.GenerateJwtAndRefreshTokenAsync(user, null);

            //Add token and refresh token to cookie
            AddTokensToCookie(token, refreshToken);

            //return token and accesstoken and user informations
            return Ok(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { Data = new AuthenticateResponseDTO { FirstName = user.FirstName, LastName = user.LastName, Token = token, RefreshToken = refreshToken, Username = user.UserName, Id = user.Id, Role = role } });
        }
        catch (Exception ex)
        {
            _logger.LogError($"DoLogin: {ex.Message}");
            return BadRequest(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.LoginError, message = ex.Message, stackTrace = ex.StackTrace, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        }
    }

    /// <summary>
    /// Logout
    /// </summary>
    /// <param name="userForLogout">email and token for logout</param>
    /// <returns>response status</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost("Logout")]
    [Produces("application/json")]
    [Consumes("application/json")]
    public async Task<IActionResult> Logout([FromBody] UserForLogoutDTO userForLogout)
    {
        var user = await _userManager.FindByEmailAsync(userForLogout.Email);
        if (user == null)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Not Authorized", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        var tokenValidationParameters = new TokenValidationParameters()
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
            ValidIssuer = _jwtSettings.ValidIssuer,
            ValidAudience = _jwtSettings.ValidAudience,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSettings.SecurityKey)),
            ClockSkew = TimeSpan.Zero,
        };

        var validatedToken = _jwtHelper.GetPrincipalFromToken(userForLogout.Token, tokenValidationParameters);
        if (validatedToken is null)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Invalid refresh token", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        var jti = validatedToken.Claims.SingleOrDefault(x => x.Type == JwtRegisteredClaimNames.Jti)?.Value;
        if (string.IsNullOrEmpty(jti))
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Invalid refresh token", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        //remove refresh tokens
        var userId = validatedToken.Claims.FirstOrDefault(x => x.Type == ClaimTypes.NameIdentifier)?.Value;
        _jwtHelper.InvalidateRefreshTokens(userId);

        return Ok();
    }

    private void AddTokensToCookie(string token, string refreshToken)
    {
        var tokencookieOptions = new CookieOptions
        {
            Expires = DateTimeOffset.UtcNow.AddMinutes(_jwtSettings.TokenExpiryInMinutes),
            HttpOnly = true,
            IsEssential = true,
            Secure = true,
            SameSite = SameSiteMode.None
        };
        Response.Cookies.Append("accessToken", token, tokencookieOptions);

        var refreshtokencookieOptions = new CookieOptions
        {
            HttpOnly = true,
            Secure = true,
            SameSite = SameSiteMode.None,
            Expires = DateTimeOffset.UtcNow.AddDays(_jwtSettings.RefreshTokenExpiryInDays),
        };
        Response.Cookies.Append("refreshToken", refreshToken, refreshtokencookieOptions);
    }

    /// <summary>
    /// Refresh token based on current refresh token; if not data is passed try to retrieve data from cookies
    /// </summary>
    /// <param name="content">current refresh token</param>
    /// <returns>new token and new refresh token</returns>
    [HttpPost("RefreshToken")]
    [Produces("application/json")]
    [Consumes("application/json")]
    [AllowAnonymous]
    public async Task<IActionResult> RefreshTokenAsync([FromBody] RefreshTokenRequestDTO content)
    {
        //retrieve access token from cookies if no data is pass by parameters
        if (string.IsNullOrEmpty(content.RefreshToken))
            content.RefreshToken = _httpContextAccessor.HttpContext.Request.Cookies["refreshToken"];

        var tokenValidationParameters = new TokenValidationParameters()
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
            ValidIssuer = _jwtSettings.ValidIssuer,
            ValidAudience = _jwtSettings.ValidAudience,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSettings.SecurityKey)),
            ClockSkew = TimeSpan.Zero,
        };

        var storedRefreshToken = await _ctx.Set<RefreshToken>().FirstOrDefaultAsync(x => x.Token == content.RefreshToken, new CancellationToken());
        if (storedRefreshToken is null)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Refresh refresh token does not exist", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        if (DateTime.UtcNow > storedRefreshToken.ExpiryDate)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Refresh refresh token has expired", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        if (storedRefreshToken.Invalidated)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Refresh refresh token has been invalidated", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        //retrieve user id
        var user_refreshtoken = _ctx.RefreshTokens.FirstOrDefault(x => x.Token == content.RefreshToken);
        if (user_refreshtoken == null)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Current user not found", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        var user = await _userManager.FindByIdAsync(user_refreshtoken.UserId);
        if (user == null)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Current user not found", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        //Check if user is active and not deleted
        if (!user.isActive || user.IsDeleted)
            return Unauthorized(new ApiBaseResponseEntityDto<AuthenticateResponseDTO>() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "User not active or deleted", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        //Regenerate tokens
        var (newToken, newRefreshToken) = await _jwtHelper.GenerateJwtAndRefreshTokenAsync(user, content.RefreshToken);

        //Add token and refresh token to cookie
        AddTokensToCookie(newToken, newRefreshToken);

        return Ok(new ApiBaseResponseEntityDto<RefreshTokenResponseDTO> { Data = new RefreshTokenResponseDTO { FirstName = user.FirstName, LastName = user.LastName, Token = newToken, RefreshToken = newRefreshToken, Username = user.UserName, Id = user.Id } });
    }

    /// <summary>
    /// Send a mail to user account with a link to update the password
    /// </summary>
    /// <param name="model">user email</param>
    /// <returns>response status</returns>
    [AllowAnonymous]
    [HttpPost("ForgotPassword")]
    public async Task<IActionResult> ForgotPassword(ForgotPasswordRequest model)
    {
        var user = _ctx.Users.Include(x => x.RefreshTokens).SingleOrDefault(x => x.Email == model.Email);

        if (user == null)
            return Unauthorized(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Current user not found", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status401Unauthorized });

        // create reset token that expires after 1 day
        try
        {
            user.ResetToken = _jwtHelper.GenerateResetToken();
            user.ResetTokenExpires = DateTime.UtcNow.AddDays(1);
            user.LastChangeAt = DateTime.UtcNow;

            _ctx.Users.Update(user);
            _ctx.SaveChanges();

            //send mail
            //string forgotpasswordUri = _deepLinkSettings.GetSection("ForgotPasswordUri").Value!;
            //if (forgotpasswordUri.Contains("{0}"))
            //{
            //    string port = Request.Host.Port != null ? $":{Request.Host.Port}" : "";
            //    string host = Request.IsHttps ? $"https://{Request.Host.Host}{port}" : $"http://{Request.Host.Host}{port}";
            //    forgotpasswordUri = forgotpasswordUri.Replace("{0}", host);
            //}
            //string link = $"{forgotpasswordUri}/{user.Email}/{user.ResetToken}";
            //string bodyHtml = $"E' stato richiesto un cambio password per l'utente {user.UserName}<br>Cliccare sul link seguente per impostare una nuova password:<br><a href=\"{link}\">{link}</a>";
            //string bodyText = $"E' stato richiesto un cambio password per l'utente {user.UserName}\nCliccare sul link seguente per impostare una nuova password:\n{link}";
            //MailMessage mailData = new(_mailSettings.GetSection("From").Value!, new List<string>() { user.Email }, null, null, "Password Dimenticata - Vittorazi Motors", bodyHtml, bodyText);
            //await _mailService.SendAsync(mailData, new CancellationToken());
        }
        catch (Exception ex)
        {
            return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseEntityDto<AuthenticateResponseDTO> { ErrorMessages = [new ErrorMessage() { errorcode = Errors.ForgotPasswordError, message = ex.Message, stackTrace = ex.StackTrace, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        }

        return Ok(new ApiBaseResponseDto());
    }

    /// <summary>
    /// Do reset password
    /// </summary>
    /// <param name="model">New password</param>
    /// <returns>response status</returns>
    [AllowAnonymous]
    [HttpPost("ResetPassword")]
    public async Task<IActionResult> ResetPassword(ResetPasswordRequestDTO model)
    {
        try
        {
            if (model == null || !ModelState.IsValid)
                return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.NotAuthorized, message = "Invalid Model State", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });

            var user = _jwtHelper.GetUserByResetToken(model.ResetToken);

            if (user != null || user.Email != model.Email)
            {
                // update password and remove reset token
                var result = await _userManager.RemovePasswordAsync(user);
                if (!result.Succeeded)
                    return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.InternalServerError, message = "Remove Password Error", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
                result = await _userManager.AddPasswordAsync(user, model.Password);
                if (!result.Succeeded)
                    return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.InternalServerError, message = "Add Password Error", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });

                user.ResetToken = null;
                user.ResetTokenExpires = null;
                user.RefreshTokens = [];
                user.LastChangeAt = DateTime.UtcNow;
                await _userManager.UpdateAsync(user);

                return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseDto());
            }
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.ResetPasswordError, message = ex.Message, stackTrace = ex.StackTrace, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        }

        return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.ResetPasswordError, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
    }

    /// <summary>
    /// Retrieve user by id
    /// <param name="id">user id</param>
    /// </summary>
    /// <returns>User info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("{id}")]
    public async Task<IActionResult> GetUserById(string id)
    {
        //Retrieve user
        var user = _ctx.Users.Include(x => x.RefreshTokens).SingleOrDefault(x => x.Id == id);
        if (user == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.BadRequest, message = "User not found", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        GetUserDTO CurrentUser = new()
        {
            Id = id,
            Email = user.Email,
            FirstName = user.FirstName,
            LastName = user.LastName,
            PhoneNumber = user.PhoneNumber,
            Role = user.Role,
            TOSAccepted = user.TOSAccepted,
            TOSAcceptedAt = user.TOSAcceptedAt,
            Address = user.Address,
            BirthDate = user.BirthDate,
            PostalCode = user.PostalCode,
            City = user.City
        };
        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<GetUserDTO>() { Data = CurrentUser });
    }

    /// <summary>
    /// Retrieve current user
    /// </summary>
    /// <returns>User info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("Me")]
    public async Task<IActionResult> GetCurrentUser()
    {
        //Retrieve user id from claims (token)
        string userId = GetUserIdFromClaims();
        //Retrieve user
        var user = _ctx.Users.Include(x => x.RefreshTokens).SingleOrDefault(x => x.Id == userId);
        if (user == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.BadRequest, message = "Current user not found", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        GetUserDTO CurrentUser = new()
        {
            Id = userId,
            Email = user.Email,
            FirstName = user.FirstName,
            LastName = user.LastName,
            PhoneNumber = user.PhoneNumber,
            Role = user.Role,
            TOSAccepted = user.TOSAccepted,
            TOSAcceptedAt = user.TOSAcceptedAt,
            Address = user.Address,
            BirthDate = user.BirthDate,
            PostalCode = user.PostalCode,
            City = user.City
        };
        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<GetUserDTO>() { Data = CurrentUser });
    }

    /// <summary>
    /// Update current user with new data
    /// </summary>
    /// <param name="id">User id</param>
    /// <param name="updateuser">New data</param>
    /// <returns>updated user info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPut("Me")]
    public async Task<IActionResult> UpdateCurrentUser(UpdateUserDTO updateuser)
    {
        //Retrieve user id from claims (token)
        string userId = GetUserIdFromClaims();

        var res = await UpdateUser(userId, updateuser);
        if (!string.IsNullOrEmpty(res.error))
            return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.UpdateUserError, message = res.error, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        else
            return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<GetUserDTO>() { Data = res.user });
    }

    /// <summary>
    /// Update user
    /// </summary>
    /// <param name="id">User id</param>
    /// <param name="updateuser">User data</param>
    /// <returns>updated user info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPut("{id}")]
    public async Task<IActionResult> UpdateSpecificUser(string id, UpdateUserDTO updateuser)
    {
        var res = await UpdateUser(id, updateuser);
        if (!string.IsNullOrEmpty(res.error))
            return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.UpdateUserError, message = res.error, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        else
            return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<GetUserDTO>() { Data = res.user });
    }

    public async Task<(string error, GetUserDTO user)> UpdateUser(string userId, UpdateUserDTO updateuser)
    {

        //Retrieve user
        var user = _ctx.Users.Include(x => x.RefreshTokens).SingleOrDefault(x => x.Id == userId);
        if (user == null)
            return ("Current user not found", new GetUserDTO());

        GetUserDTO CurrentUser = new();
        try
        {
            if (!string.IsNullOrEmpty(updateuser.FirstName)) user.FirstName = updateuser.FirstName;
            if (!string.IsNullOrEmpty(updateuser.LastName)) user.LastName = updateuser.LastName;
            if (!string.IsNullOrEmpty(updateuser.PhoneNumber)) user.PhoneNumber = updateuser.PhoneNumber;
            if (!string.IsNullOrEmpty(updateuser.Address)) user.Address = updateuser.Address;
            if (!string.IsNullOrEmpty(updateuser.City)) user.City = updateuser.City;
            if (!string.IsNullOrEmpty(updateuser.PostalCode)) user.PostalCode = updateuser.PostalCode;
            if (updateuser.BirthDate != null) user.BirthDate = DateTime.SpecifyKind(updateuser.BirthDate ?? DateTime.UtcNow, DateTimeKind.Utc);
            if (updateuser.TOSAccepted != null) user.TOSAccepted = updateuser.TOSAccepted ?? false;
            if (updateuser.TOSAcceptedAt != null) user.TOSAcceptedAt = DateTime.SpecifyKind(updateuser.TOSAcceptedAt ?? DateTime.UtcNow, DateTimeKind.Utc);

            if (!string.IsNullOrEmpty(updateuser.Password))
            {
                // update password and remove reset token
                var result = await _userManager.RemovePasswordAsync(user);
                if (!result.Succeeded)
                    return ("Remove Password Error", new GetUserDTO());
                result = await _userManager.AddPasswordAsync(user, updateuser.Password);
                if (!result.Succeeded)
                    return ("Add Password Error", new GetUserDTO());
            }
            user.LastChangeAt = DateTime.UtcNow;
            await _userManager.UpdateAsync(user);

            CurrentUser = new()
            {
                Id = userId,
                Email = user.Email,
                FirstName = user.FirstName,
                LastName = user.LastName,
                PhoneNumber = user.PhoneNumber,
                Role = user.Role,
                TOSAccepted = user.TOSAccepted,
                TOSAcceptedAt = user.TOSAcceptedAt,
                Address = user.Address,
                BirthDate = user.BirthDate,
                PostalCode = user.PostalCode,
                City = user.City
            };
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return (ex.Message, new GetUserDTO());
        }

        return (string.Empty, CurrentUser);
    }

    /// <summary>
    /// Delete current user
    /// </summary>
    /// <param name="id">User id</param>
    /// <returns>response status</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpDelete("Me")]
    public async Task<IActionResult> DeleteCurrentUser()
    {
        //Retrieve user id from claims (token)
        string userId = GetUserIdFromClaims();
        //Retrieve user
        var user = _ctx.Users.Include(x => x.RefreshTokens).SingleOrDefault(x => x.Id == userId);
        if (user == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.BadRequest, message = "Current user not found", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        try
        {
            user.isActive = false;
            user.IsDeleted = true;
            await _userManager.UpdateAsync(user);
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.DeleteUserError, message = ex.Message, stackTrace = ex.StackTrace, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseDto());
    }

    /// <summary>
    /// Delete user
    /// </summary>
    /// <param name="id">User id</param>
    /// <returns>response status</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteUser(string id)
    {
        //Retrieve user
        var user = _ctx.Users.Include(x => x.RefreshTokens).SingleOrDefault(x => x.Id == id);
        if (user == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { errorcode = Errors.BadRequest, message = "Current user not found", severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status400BadRequest });

        try
        {
            user.isActive = false;
            user.IsDeleted = true;
            await _userManager.UpdateAsync(user);
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return StatusCode(StatusCodes.Status500InternalServerError, new ApiBaseResponseDto { ErrorMessages = [new ErrorMessage() { errorcode = Errors.DeleteUserError, message = ex.Message, stackTrace = ex.StackTrace, severity = ErrorMessage.Severity.Error }], StatusCode = StatusCodes.Status500InternalServerError });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseDto());
    }

    /// <summary>
    /// Retrieve userid from claims
    /// </summary>
    private string GetUserIdFromClaims()
    {
        return _httpContextAccessor.HttpContext?.User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? "-1";
    }

}