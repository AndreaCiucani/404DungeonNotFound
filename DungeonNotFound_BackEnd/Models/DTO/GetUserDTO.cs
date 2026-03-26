using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.DTO
{
    public class GetUserDTO
    {
        [Required]
        public string Id { get; set; }
        [Required]
        public string FirstName { get; set; }
        [Required]
        public string LastName { get; set; }
        [Required]
        public string Email { get; set; }
        public string? Role { get; set; }
        public string? PhoneNumber { get; set; }
        public DateTime? BirthDate { get; set; }
        public string? Address { get; set; }
        public string? City { get; set; }
        public string? PostalCode { get; set; }
        public bool TOSAccepted { get; set; }
        public DateTime TOSAcceptedAt { get; set; }
    }
}
