using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.Entity;

public class EventUserCharacter : EntityBase
{
    [Required]
    public string UserId { get; set; }
    [Required]
    public ApplicationUser User { get; set; }

    [Required]
    public long EventId { get; set; }
    [Required]
    public Event Event { get; set; }

    [Required]
    public long CharacterId { get; set; }
    [Required]
    public Character Character { get; set; }
}