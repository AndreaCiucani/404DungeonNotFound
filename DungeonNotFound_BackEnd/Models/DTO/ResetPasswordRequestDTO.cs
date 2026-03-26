using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.DTO;

public class ResetPasswordRequestDTO
{
    [Required]
    public string Email { get; set; }

    [Required]
    public string ResetToken { get; set; }

    [Required]
    [MinLength(6)]
    public string Password { get; set; }

    [Required]
    [Compare("Password")]
    public string ConfirmPassword { get; set; }
}
