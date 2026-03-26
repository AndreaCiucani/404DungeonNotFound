using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.Entity;

public class Character : EntityBase
{
    [Required]
    public string Stats { get; set; }

    public string UserId { get; set; }
    public ApplicationUser User { get; set; }

    public virtual ICollection<EventUserCharacter> EventUserCharacters { get; set; } = [];
}