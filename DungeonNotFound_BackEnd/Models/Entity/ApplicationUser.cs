using Microsoft.AspNetCore.Identity;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace _404DungeonNotFound.Models.Entity;

public class ApplicationUser : IdentityUser
{

    [Required]
    public string FirstName { get; set; }
    [Required]
    public string LastName { get; set; }

    [Column(TypeName = "TEXT")]
    public string? ResetToken { get; set; }
    public DateTime? ResetTokenExpires { get; set; }
    public DateTime? BirthDate { get; set; }
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? PostalCode { get; set; }
    public string? Role { get; set; }

    [Required]
    [DefaultValue(false)]
    public bool isActive { get; set; }

    [Required]
    [DefaultValue(false)]
    public bool IsDeleted { get; set; }

    [NotMapped]
    public string? NewPassword { get; set; }

    [Required]
    public bool TOSAccepted { get; set; }
    public DateTime TOSAcceptedAt { get; set; }

    public bool? IsDM { get; set; } = false;

    public DateTime CreatedAt { get; set; }
    public DateTime LastChangeAt { get; set; }

    public virtual ICollection<RefreshToken> RefreshTokens { get; set; } = [];

    public virtual ICollection<EventUserCharacter> EventUserCharacters { get; set; } = [];
    public virtual ICollection<Character> Characters { get; set; } = [];
}