using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.Entity;

public class Event : EntityBase
{
    public enum Genre
    {
        Horror = 0,
        Adventure = 1,
        Romance = 2,
        Mistery = 3,
        SciFi = 4
    }
    public enum Type
    {
        D_D = 0,
        CallOfCthuhlu = 1,
        VampireTheMasquerade = 2
    }
    public enum Level
    {
        Beginner = 0,
        Intermediate = 1,
        Advanced = 2,
        Pro = 3
    }

    [Required]
    public string Title { get; set; }
    [Required]
    public string Description { get; set; }
    [Required]
    public Genre EventGenre { get; set; }
    [Required]
    public Type EventType { get; set; }
    [Required]
    public DateTime Date { get; set; }
    [Required]
    public int Duration { get; set; }
    [Required]
    public Level EventLevel { get; set; }
    [Required]
    public int PlayersNumber { get; set; }

    public virtual ICollection<Story> Stories { get; set; } = [];
    public virtual ICollection<EventUserCharacter> EventUserCharacters { get; set; } = [];
}