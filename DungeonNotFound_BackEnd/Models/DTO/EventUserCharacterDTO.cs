using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.Entity;

public class EventUserCharacterDTO
{
    public string? UserId { get; set; }

    public long? EventId { get; set; }

    public long? CharacterId { get; set; }
}