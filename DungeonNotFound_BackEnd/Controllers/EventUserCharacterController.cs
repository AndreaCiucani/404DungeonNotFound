using _404DungeonNotFound.Framework;
using _404DungeonNotFound.Models.DTO;
using _404DungeonNotFound.Models.Entity;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace _404DungeonNotFound.Controllers;

[ApiController]
[Route(ApiRoutes.BaseController)]
[Authorize(AuthenticationSchemes = "JWTScheme")]
public class EventUserCharacterController : ControllerBase
{
    private readonly ApplicationDbContext _ctx;
    private readonly ILogger<EventUserCharacterController> _logger;

    public EventUserCharacterController(ApplicationDbContext ctx, ILogger<EventUserCharacterController> logger)
    {
        _ctx = ctx;
        _logger = logger;
    }

    /// <summary>
    /// Retrieve a eventusercharacter by id
    /// </summary>
    /// <param name="id">eventusercharacter id</param>
    /// <returns>eventusercharacter info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("{id}")]
    public async Task<IActionResult> Get(long id)
    {
        //Retrieve item
        var item = _ctx.eventusercharacter.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<EventUserCharacter>() { Data = item });
    }

    /// <summary>
    /// Retrieve all eventusercharacter
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("GetAll")]
    public async Task<IActionResult> GetAll()
    {
        //Retrieve all items
        var items = _ctx.eventusercharacter.ToList();

        return StatusCode(StatusCodes.Status200OK, new APIBaseResponseListEntityDTO<EventUserCharacter>() { Data = items });
    }

    /// <summary>
    /// Update eventusercharacter by id
    /// </summary>
    /// <param name="id">eventusercharacter id</param>
    /// <param name="toupdate">New eventusercharacter data</param>
    /// <returns>eventusercharacter info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPut("{id}")]
    public async Task<IActionResult> Update(long id, EventUserCharacterDTO toupdate)
    {
        //Retrieve item
        var item = _ctx.eventusercharacter.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        try
        {
            if (!string.IsNullOrEmpty(toupdate.UserId)) item.UserId = toupdate.UserId;
            if (toupdate.EventId != null) item.EventId = toupdate.EventId ?? 0;
            if (toupdate.CharacterId != null) item.CharacterId = toupdate.CharacterId ?? 0;
            item.LastUpdatedOn = DateTime.UtcNow;
            item = _ctx.eventusercharacter.Update(item).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<EventUserCharacter>() { Data = item });
    }

    /// <summary>
    /// Create new eventusercharacter
    /// </summary>
    /// <param name="tocreate">eventusercharacter data</param>
    /// <returns>eventusercharacter info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost]
    public async Task<IActionResult> Create(EventUserCharacterDTO tocreate)
    {
        EventUserCharacter ev = new();
        try
        {
            ev = new()
            {
                Id = 0,
                CharacterId = tocreate.CharacterId ?? 0,
                EventId = tocreate.EventId ?? 0,
                UserId = tocreate.UserId,
                CreatedOn = DateTime.UtcNow,
                LastUpdatedOn = DateTime.UtcNow
            };
            ev = _ctx.eventusercharacter.Add(ev).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<EventUserCharacter>() { Data = ev });
    }

    /// <summary>
    /// Delete eventusercharacter by id
    /// </summary>
    /// <param name="id">eventusercharacter id</param>
    /// <returns>response status</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(long id)
    {
        //Retrieve item
        var item = _ctx.eventusercharacter.SingleOrDefault(x => x.Id == id);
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