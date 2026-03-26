namespace _404DungeonNotFound.Models.Entity;

public class EventDTO
{
    public string? Title { get; set; }
    public string? Description { get; set; }
    public Event.Genre? EventGenre { get; set; }
    public Event.Type? EventType { get; set; }
    public DateTime? Date { get; set; }
    public int? Duration { get; set; }
    public Event.Level? EventLevel { get; set; }
    public int? PlayersNumber { get; set; }
}