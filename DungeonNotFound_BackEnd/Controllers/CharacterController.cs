using _404DungeonNotFound.Framework;
using _404DungeonNotFound.Models.DTO;
using _404DungeonNotFound.Models.Entity;
using _404DungeonNotFound.Models.Entity.DnD;
using GenerativeAI;
using GenerativeAI.Types;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using System.Security.Claims;

namespace _404DungeonNotFound.Controllers;

[ApiController]
[Route(ApiRoutes.BaseController)]
[Authorize(AuthenticationSchemes = "JWTScheme")]
public class CharacterController : ControllerBase
{
    private readonly ApplicationDbContext _ctx;
    private readonly ILogger<CharacterController> _logger;
    private readonly IHttpContextAccessor _httpContextAccessor;
    private readonly IConfigurationSection _AISettings;

    public CharacterController(ApplicationDbContext ctx, ILogger<CharacterController> logger, IHttpContextAccessor httpContextAccessor, IConfiguration config)
    {
        _ctx = ctx;
        _logger = logger;
        _httpContextAccessor = httpContextAccessor;
        _AISettings = config.GetSection("AISettings");
    }

    /// <summary>
    /// Retrieve a Character by id
    /// </summary>
    /// <param name="id">Character id</param>
    /// <returns>Character info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("{id}")]
    public async Task<IActionResult> Get(long id)
    {
        //Retrieve item
        var item = _ctx.Characters.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Character>() { Data = item });
    }

    /// <summary>
    /// Retrieve all Characters
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("GetAll")]
    public async Task<IActionResult> GetAll()
    {
        //Retrieve all items
        var items = _ctx.Characters.ToList();

        return StatusCode(StatusCodes.Status200OK, new APIBaseResponseListEntityDTO<Character>() { Data = items });
    }

    /// <summary>
    /// Update Character by id
    /// </summary>
    /// <param name="id">Character id</param>
    /// <param name="toupdate">New Character data</param>
    /// <returns>Character info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPut("{id}")]
    public async Task<IActionResult> Update(long id, CharacterDTO toupdate)
    {
        //Retrieve user id from claims (token)
        string? UserId = GetUserIdFromClaims();

        //Retrieve item
        var item = _ctx.Characters.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        try
        {
            if (!string.IsNullOrEmpty(toupdate.Stats)) item.Stats = toupdate.Stats;

            item.UserId = UserId;
            item.LastUpdatedOn = DateTime.UtcNow;
            item = _ctx.Characters.Update(item).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Character>() { Data = item });
    }

    /// <summary>
    /// Create new Character
    /// </summary>
    /// <param name="tocreate">Character data</param>
    /// <returns>Character info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost]
    public async Task<IActionResult> Create(CharacterDTO tocreate)
    {
        Character ev = new();
        try
        {
            //Retrieve user id from claims (token)
            string? UserId = GetUserIdFromClaims();

            ev = new()
            {
                Id = 0,
                Stats = tocreate.Stats,
                UserId = UserId,
                CreatedOn = DateTime.UtcNow,
                LastUpdatedOn = DateTime.UtcNow
            };
            ev = _ctx.Characters.Add(ev).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Character>() { Data = ev });
    }

    /// <summary>
    /// Create new random Character
    /// </summary>
    /// <returns>Character info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost("CreateRandom")]
    public async Task<IActionResult> CreateRandom(CharacterRandomDTO tocreate)
    {
        Character character = new();
        try
        {
            var item = _ctx.Users.SingleOrDefault(x => x.Id == tocreate.UserId);
            if (item == null)
                return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "User Id not found", severity = ErrorMessage.Severity.Error }] });

            //retrieve apikey from settings (appsettings.json)
            string gemini_apiKey = _AISettings.GetSection("GoogleAI_APIKey").Value!;

            var googleAI = new GoogleAi(gemini_apiKey);
            var model = googleAI.CreateGenerativeModel("models/gemini-2.5-flash");
            //DnDCharacter emptyclass = new();
            //load dnd class structure (text file)
            string dndclass_content = System.IO.File.ReadAllText($"{System.Environment.CurrentDirectory}/Resources/DnDCharacter.txt");
            //base prompt
            GenerateContentRequest req = new();
            req.GenerationConfig = new GenerationConfig() { Temperature = 1 };      //no creativity
            req.AddText($"Genera un personaggio casuale data questa classe c#. " +
                $"Ritorna il risultato sotto forma di json." +
                $"Utilizza la struttura della classe così come è stata fornita senza modificarla ne modificare i nomi dei campi." +
                $"Compila tutti i campi della classe." +
                $"Ritorna solo il risultato json senza altri commenti\r\n" +
                $"{dndclass_content}.\r\n");

            //add special content if passed as parameters
            if (!string.IsNullOrEmpty(tocreate.Name)) req.AddText($"Il personaggio dovrà chiamarsi {tocreate.Name}.\r\n");
            if (!string.IsNullOrEmpty(tocreate.Class)) req.AddText($"Il personaggio dovrà avere questa classe {tocreate.Class}.\r\n");
            if (tocreate.ClassLevel != null) req.AddText($"Il personaggio dovrà avere per la classe questo livello {tocreate.ClassLevel}.\r\n");
            if (!string.IsNullOrEmpty(tocreate.Race)) req.AddText($"Il personaggio dovrà avere questa razza {tocreate.Race}.\r\n");
            var response = await model.GenerateContentAsync(req);
            var result = response.Text();

            //clean result
            result = result.Replace("\\n", "").Replace("\\r", "").Replace("```", "").Replace("```json", "").Replace("json", "");

            character = new()
            {
                Id = 0,
                Stats = result,
                UserId = tocreate.UserId!,
                CreatedOn = DateTime.UtcNow,
                LastUpdatedOn = DateTime.UtcNow
            };
            character = _ctx.Characters.Add(character).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Character>() { Data = character });
    }

    /// <summary>
    /// Retrieve userid from claims
    /// </summary>
    private string? GetUserIdFromClaims()
    {
        return _httpContextAccessor.HttpContext?.User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? null;
    }

    /// <summary>
    /// Delete Character by id
    /// </summary>
    /// <param name="id">Character id</param>
    /// <returns>response status</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(long id)
    {
        //Retrieve item
        var item = _ctx.Characters.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        try
        {
            _ctx.Remove(item);
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseDto());
    }

}