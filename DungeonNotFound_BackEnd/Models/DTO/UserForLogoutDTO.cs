using System.ComponentModel.DataAnnotations;

namespace _404DungeonNotFound.Models.DTO
{
    public class UserForLogoutDTO
    {
        [Required]
        public string Email { get; set; }
        [Required]
        public string Token { get; set; }
    }
}
