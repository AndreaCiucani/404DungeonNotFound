using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.DTO
{
    public class UserForAuthenticationDTO
    {
        [Required]
        public string Email { get; set; }
        [Required]
        public string Password { get; set; }
    }
}
