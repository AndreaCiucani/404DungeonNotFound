using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.Entity;

public class Story : EntityBase
{
    [Required]
    public string UserId { get; set; }
    public ApplicationUser User { get; set; }

    [Required]
    public string Text { get; set; }
    [Required]
    public int Order { get; set; }

    [Required]
    public long EventId { get; set; }
    public Event Event { get; set; }
}