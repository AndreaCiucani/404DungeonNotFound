using _404DungeonNotFound.Framework;
using _404DungeonNotFound.Models.DTO;
using _404DungeonNotFound.Models.Entity;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace _404DungeonNotFound.Controllers;

[ApiController]
[Route(ApiRoutes.BaseController)]
[Authorize(AuthenticationSchemes = "JWTScheme")]
public class EventController : ControllerBase
{
    private readonly ApplicationDbContext _ctx;
    private readonly ILogger<EventController> _logger;

    public EventController(ApplicationDbContext ctx, ILogger<EventController> logger)
    {
        _ctx = ctx;
        _logger = logger;
    }

    /// <summary>
    /// Retrieve a event by id
    /// </summary>
    /// <param name="id">event id</param>
    /// <returns>Event info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("{id}")]
    public async Task<IActionResult> Get(long id)
    {
        //Retrieve item
        var item = _ctx.Events.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Event>() { Data = item });
    }

    /// <summary>
    /// Retrieve all events
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("GetAll")]
    public async Task<IActionResult> GetAll()
    {
        //Retrieve all items
        var items = _ctx.Events.ToList();

        return StatusCode(StatusCodes.Status200OK, new APIBaseResponseListEntityDTO<Event>() { Data = items });
    }

    /// <summary>
    /// Update event by id
    /// </summary>
    /// <param name="id">event id</param>
    /// <param name="toupdate">New event data</param>
    /// <returns>event info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPut("{id}")]
    public async Task<IActionResult> Update(long id, EventDTO toupdate)
    {
        //Retrieve item
        var item = _ctx.Events.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        try
        {
            if (!string.IsNullOrEmpty(toupdate.Title)) item.Title = toupdate.Title;
            if (!string.IsNullOrEmpty(toupdate.Description)) item.Description = toupdate.Description;
            if (toupdate.EventGenre != null) item.EventGenre = toupdate.EventGenre ?? 0;
            if (toupdate.Duration != null) item.Duration = toupdate.Duration ?? 0;
            if (toupdate.EventLevel != null) item.EventLevel = toupdate.EventLevel ?? 0;
            if (toupdate.PlayersNumber != null) item.PlayersNumber = toupdate.PlayersNumber ?? 0;
            if (toupdate.EventType != null) item.EventType = toupdate.EventType ?? 0;
            if (toupdate.Date != null) item.Date = toupdate.Date ?? DateTime.Now;
            item.LastUpdatedOn = DateTime.UtcNow;
            item = _ctx.Events.Update(item).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Event>() { Data = item });
    }

    /// <summary>
    /// Create new Event
    /// </summary>
    /// <param name="tocreate">Event data</param>
    /// <returns>Event info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost]
    public async Task<IActionResult> Create(EventDTO tocreate)
    {
        Event ev = new();
        try
        {
            ev = new()
            {
                Id = 0,
                Title = tocreate.Title,
                Description = tocreate.Description,
                Date = tocreate.Date ?? DateTime.Now,
                EventType = tocreate.EventType ?? 0,
                PlayersNumber = tocreate.PlayersNumber ?? 0,
                EventLevel = tocreate.EventLevel ?? 0,
                Duration = tocreate.Duration ?? 0,
                EventGenre = tocreate.EventGenre ?? 0,
                CreatedOn = DateTime.UtcNow,
                LastUpdatedOn = DateTime.UtcNow
            };
            ev = _ctx.Events.Add(ev).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Event>() { Data = ev });
    }

    /// <summary>
    /// Delete Event by id
    /// </summary>
    /// <param name="id">Event id</param>
    /// <returns>response status</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(long id)
    {
        //Retrieve item
        var item = _ctx.Events.SingleOrDefault(x => x.Id == id);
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