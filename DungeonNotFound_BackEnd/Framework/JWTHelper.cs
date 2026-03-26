using _404DungeonNotFound.Models.Entity;
using _404DungeonNotFound.Models.Internal;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;

namespace _404DungeonNotFound.Framework
{
    public class JWTHelper
    {
        private readonly ApplicationDbContext _ctx;
        private readonly JwtSettings _jwtSettings;
        protected readonly UserManager<ApplicationUser> _userManager;

        public JWTHelper(ApplicationDbContext ctx, IOptions<JwtSettings> jwtSettings, UserManager<ApplicationUser> userManager)
        {
            _ctx = ctx;
            _jwtSettings = jwtSettings.Value;
            _userManager = userManager;
        }

        /// <summary>
        /// Generate new Token and Refresh token for user
        /// </summary>
        /// <param name="user">Application User</param>
        /// <param name="existingRefreshToken">Current refresh token</param>
        public async Task<(string token, string refreshToken)> GenerateJwtAndRefreshTokenAsync(ApplicationUser user, string? existingRefreshToken)
        {
            var roles = await _userManager.GetRolesAsync(user);
            var userRole = roles.FirstOrDefault() ?? ApplicationDbContext.RoleUser;

            var token = GenerateJwtToken(user, userRole);
            var refreshToken = await GenerateRefreshTokenAsync(token, user, existingRefreshToken);

            return (token, refreshToken);
        }

        /// <summary>
        /// Generate Refresh Token for user
        /// </summary>
        /// <param name="token">current token</param>
        /// <param name="user">current user</param>
        /// <param name="existingRefreshToken">refresh token</param>
        public async Task<string> GenerateRefreshTokenAsync(string token, ApplicationUser user, string? existingRefreshToken)
        {
            var tokenHandler = new JwtSecurityTokenHandler();
            var jwtToken = tokenHandler.ReadJwtToken(token);
            var jti = jwtToken.Id;

            var refreshToken = new RefreshToken
            {
                Token = Guid.NewGuid().ToString(),
                JwtId = jti,
                UserId = user.Id,
                ExpiryDate = DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpiryInDays),
                CreatedAtUtc = DateTime.UtcNow,
            };

            if (!string.IsNullOrEmpty(existingRefreshToken))
            {
                var existingToken = await _ctx.Set<RefreshToken>().FirstOrDefaultAsync(x => x.Token == existingRefreshToken);
                if (existingToken != null)
                {
                    _ctx.Set<RefreshToken>().Remove(existingToken);
                }
            }
            await _ctx.AddAsync(refreshToken);
            await _ctx.SaveChangesAsync();

            return refreshToken.Token;
        }

        /// <summary>
        /// Generate JWT token by role
        /// </summary>
        /// <param name="user">Current user</param>
        /// <param name="userRole">Current role</param>
        public string GenerateJwtToken(ApplicationUser user, string userRole)
        {
            var securityKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSettings.SecurityKey));
            var credentials = new SigningCredentials(securityKey, SecurityAlgorithms.HmacSha256);

            var tokenId = Guid.NewGuid().ToString();
            List<Claim> claims = [
                new Claim(type:ClaimTypes.NameIdentifier, value:user.Id),
            new Claim(type:ClaimTypes.Name, value: $"{user.LastName} {user.FirstName}"),
            new(JwtRegisteredClaimNames.Sub, user.Email!),
            new(JwtRegisteredClaimNames.Jti, tokenId),
            new Claim(ClaimTypes.Role, userRole)
            ];

            var token = new JwtSecurityToken(
                issuer: _jwtSettings.ValidIssuer,
                audience: _jwtSettings.ValidAudience,
                claims: claims,
                expires: DateTime.Now.AddMinutes(_jwtSettings.TokenExpiryInMinutes),
                signingCredentials: credentials
            );

            return new JwtSecurityTokenHandler().WriteToken(token);
        }

        /// <summary>
        /// Get claims from token
        /// </summary>
        /// <param name="token">current token</param>
        /// <param name="parameters">validation token parameter</param>
        public ClaimsPrincipal? GetPrincipalFromToken(string token, TokenValidationParameters parameters)
        {
            var tokenHandler = new JwtSecurityTokenHandler();

            try
            {
                var tokenValidationParameters = parameters.Clone();
                tokenValidationParameters.ValidateLifetime = false;
                var principal = tokenHandler.ValidateToken(token, tokenValidationParameters, out var validatedToken);
                return IsJwtWithValidSecurityAlgorithm(validatedToken) ? principal : null;
            }
            catch
            {
                return null;
            }
        }

        /// <summary>
        /// Generate a new reset token
        /// </summary>
        public string GenerateResetToken()
        {
            // token is a cryptographically strong random sequence of values
            var token = Convert.ToHexString(RandomNumberGenerator.GetBytes(64));

            // ensure token is unique by checking against db
            var tokenIsUnique = !_ctx.Users.Any(x => x.ResetToken == token);
            if (!tokenIsUnique)
                return GenerateResetToken();

            return token;
        }

        /// <summary>
        /// Retrieve user from reset token
        /// </summary>
        /// <param name="resettoken">Reset Token generated by GenerateResetToken method</param>
        public ApplicationUser? GetUserByResetToken(string resettoken)
        {
            var user = _ctx.Users.Include(x => x.RefreshTokens).FirstOrDefault(x => x.ResetToken == resettoken && x.ResetTokenExpires > DateTime.UtcNow);
            return user;
        }

        public void InvalidateRefreshTokens(string UserId)
        {
            _ctx.RefreshTokens.RemoveRange(_ctx.RefreshTokens.Where(x => x.UserId == UserId));
            _ctx.SaveChanges();
        }

        /// <summary>
        /// Check if token is valid for current algorithm
        /// </summary>
        /// <param name="validatedToken">token</param>
        private static bool IsJwtWithValidSecurityAlgorithm(SecurityToken validatedToken)
            => validatedToken is JwtSecurityToken jwtSecurityToken && jwtSecurityToken.Header.Alg.Equals(SecurityAlgorithms.HmacSha256, StringComparison.InvariantCultureIgnoreCase);

    }
}
