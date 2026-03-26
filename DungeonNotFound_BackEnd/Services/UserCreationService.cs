using _404DungeonNotFound.Framework;
using _404DungeonNotFound.Models.Entity;
using Microsoft.AspNetCore.Identity;

namespace _404DungeonNotFound.Services
{
    public class UserCreationService
    {
        private readonly ApplicationDbContext _ctx;
        private readonly UserManager<ApplicationUser> _userManager;
        
        public const string AdminEmail = "master@dnd.it";
        private const string AdminPassword = $"Test@1234";
           
        public UserCreationService(UserManager<ApplicationUser> userManager, ApplicationDbContext ctx)
        {
            _userManager = userManager;
            _ctx = ctx;
        }

        public async Task EnsureDefaultUsersAndRolesAsync()
        {
            // Crea utenti DM
            await EnsureUserAsync(ApplicationDbContext.RoleAdmin, AdminEmail, AdminPassword, "DM", "DM");
        }

        /// <param name="role"></param>
        /// <param name="email"></param>
        /// <param name="password"></param>
        /// <param name="firstName"></param>
        /// <param name="lastName"></param>
        private async Task<ApplicationUser?> EnsureUserAsync(string role, string email, string password,  string firstName, string lastName )
        {
            if (!_userManager.Users.Where(x => x.Email == email).Any())
            {
                var newUser = new ApplicationUser
                {
                    FirstName = firstName,
                    LastName = lastName,
                    UserName = email,
                    Email = email,
                    Role = role,
                    TOSAccepted = true,
                    TOSAcceptedAt = DateTime.UtcNow,
                    isActive = true,
                    IsDeleted = false,
                    IsDM = true,
                    CreatedAt = DateTime.UtcNow,
                    LastChangeAt = DateTime.UtcNow
                };

                IdentityResult result = await _userManager.CreateAsync(newUser, password);

                var isinrole = await _userManager.IsInRoleAsync(newUser, ApplicationDbContext.RoleAdmin);

                if (result.Succeeded || !isinrole)
                {
                    await _userManager.AddToRoleAsync(newUser, role);
                    return newUser;
                }
            }
            
            return null;
        }
    }
}