using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.Internal;

public class JwtSettings
{
    [Required]
    public required string SecurityKey { get; set; }
    [Required]
    public required string SecurityKeyCryptDecrypt { get; set; }
    [Required]
    public required string ValidIssuer { get; set; }
    [Required]
    public required string ValidAudience { get; set; }
    [Required]
    public required long TokenExpiryInMinutes { get; set; }
    [Required]
    public required long RefreshTokenExpiryInDays { get; set; }
}