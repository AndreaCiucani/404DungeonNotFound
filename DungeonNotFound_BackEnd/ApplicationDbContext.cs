using _404DungeonNotFound.Models.Entity;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using System.ComponentModel;

namespace _404DungeonNotFound.Framework;

public partial class ApplicationDbContext : IdentityDbContext
{
    [Description("Administrator Role")] public const string RoleAdmin = "Administrator";
    [Description("User Role")] public const string RoleUser = "User";

    #region  DBSET

    public required virtual DbSet<ApplicationUser> Users { get; set; }
    public required virtual DbSet<RefreshToken> RefreshTokens { get; set; }
    public required virtual DbSet<Event> Events { get; set; }
    public required virtual DbSet<Character> Characters { get; set; }
    public required virtual DbSet<Story> Stories { get; set; }
    public required virtual DbSet<EventUserCharacter> eventusercharacter { get; set; }

    #endregion

    public string _connectionString { get; set; } = string.Empty;
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options) : base(options)
    {

    }

    partial void OnModelBuilding(ModelBuilder modelBuilder);

    protected override void OnConfiguring(DbContextOptionsBuilder optionsBuilder)
    {
#if DEBUG
        optionsBuilder
            .LogTo(Console.WriteLine, new[] { RelationalEventId.CommandExecuted })
            .EnableSensitiveDataLogging()
            .EnableDetailedErrors();

#endif
        optionsBuilder.ConfigureWarnings(warnings =>
                 warnings.Ignore(RelationalEventId.PendingModelChangesWarning));
    }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {

        modelBuilder.Entity<IdentityRole>().HasData(
            new IdentityRole
            {
                Name = RoleAdmin,
                NormalizedName = RoleAdmin.ToUpper()
            },
            new IdentityRole
            {
                Name = RoleUser,
                NormalizedName = RoleUser.ToUpper()
            }
        );

        //Refresh Token
        modelBuilder.Entity<RefreshToken>().HasKey(e => e.Token);
        modelBuilder.Entity<RefreshToken>().Property(e => e.JwtId).IsRequired();
        modelBuilder.Entity<RefreshToken>().Property(e => e.ExpiryDate).IsRequired();
        modelBuilder.Entity<RefreshToken>().Property(e => e.Invalidated).IsRequired();
        modelBuilder.Entity<RefreshToken>().Property(e => e.UserId).IsRequired();
        modelBuilder.Entity<RefreshToken>().Property(e => e.CreatedAtUtc).IsRequired();
        modelBuilder.Entity<RefreshToken>().Property(e => e.UpdatedAtUtc);
        modelBuilder.Entity<RefreshToken>().HasOne(e => e.User)
            .WithMany()
            .HasForeignKey(e => e.UserId);

        modelBuilder.Entity<RefreshToken>()
            .HasOne(d => d.User)
            .WithMany(p => p.RefreshTokens)
            .OnDelete(DeleteBehavior.Cascade);

        //Application User
        modelBuilder
            .Entity<ApplicationUser>()
            .HasMany(p => p.RefreshTokens)
            .WithOne(p => p.User)
            .OnDelete(DeleteBehavior.Cascade);

        //Event
        modelBuilder.Entity<Event>().HasKey(e => e.Id);

        //Character
        modelBuilder.Entity<Character>().HasKey(e => e.Id);
        modelBuilder.Entity<Character>()
           .HasOne(d => d.User)
           .WithMany(p => p.Characters)
           .OnDelete(DeleteBehavior.Cascade)
           .HasForeignKey(x => x.UserId)
           .IsRequired(true);

        //Story
        modelBuilder.Entity<Story>().HasKey(e => e.Id);
        modelBuilder.Entity<Story>()
           .HasOne(d => d.Event)
           .WithMany(p => p.Stories)
           .OnDelete(DeleteBehavior.Cascade)
           .HasForeignKey(x => x.EventId)
           .IsRequired(true);

        //EventUser
        modelBuilder.Entity<EventUserCharacter>()
            .HasKey(x => new { x.EventId, x.CharacterId, x.UserId });

        modelBuilder.Entity<EventUserCharacter>()
            .HasOne(x => x.Event)
            .WithMany(a => a.EventUserCharacters)
            .HasForeignKey(x => x.EventId)
            .OnDelete(DeleteBehavior.Cascade);

        modelBuilder.Entity<EventUserCharacter>()
            .HasOne(x => x.User)
            .WithMany(a => a.EventUserCharacters)
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        modelBuilder.Entity<EventUserCharacter>()
            .HasOne(x => x.Character)
            .WithMany(a => a.EventUserCharacters)
            .HasForeignKey(x => x.CharacterId)
            .OnDelete(DeleteBehavior.Cascade);



        base.OnModelCreating(modelBuilder);

    }

}