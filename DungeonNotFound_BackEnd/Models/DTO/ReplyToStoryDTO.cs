namespace _404DungeonNotFound.Models.Entity;

public class ReplyToStoryDTO
{
    public long EventId { get; set; }
    public long CharacterId { get; set; }
    public string Request { get; set; } = "";
}