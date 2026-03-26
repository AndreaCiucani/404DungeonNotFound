using _404DungeonNotFound.Framework;
using _404DungeonNotFound.Models.DTO;
using _404DungeonNotFound.Models.Entity;
using _404DungeonNotFound.Models.Entity.DnD;
using GenerativeAI;
using GenerativeAI.Types;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Newtonsoft.Json;
using OpenAI.Chat;
using OpenAI.Images;

namespace _404DungeonNotFound.Controllers;

[ApiController]
[Route(ApiRoutes.BaseController)]
[Authorize(AuthenticationSchemes = "JWTScheme")]
public class StoryController : ControllerBase
{
    private readonly ApplicationDbContext _ctx;
    private readonly ILogger<StoryController> _logger;
    private readonly IConfigurationSection _AISettings;
    private string _serviceAccountKeyPath;

    public StoryController(ApplicationDbContext ctx, ILogger<StoryController> logger, IConfiguration config)
    {
        _ctx = ctx;
        _logger = logger;
        _AISettings = config.GetSection("AISettings");

        _serviceAccountKeyPath = "";
    }

    /// <summary>
    /// Test story creation
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost("TestRAG")]
    public async Task<IActionResult> TestRAG()
    {
        string gemini_apiKey = _AISettings.GetSection("GoogleAI_APIKey").Value!;
   
        //var retrieverModel = new SemanticRetrieverModel("models/gemini-2.5-flash", gemini_apiKey, );
        return StatusCode(StatusCodes.Status200OK);
    }


    /// <summary>
    /// Test story creation
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost("TestStoryCreation")]
    public async Task<IActionResult> TestStoryCreation([FromBody] CreateStoryDTO content)
    {
        string result = string.Empty;
        try
        {
            //retrieve apikey from settings (appsettings.json)
            string openai_key = _AISettings.GetSection("OpenAI_APIKey").Value!;

            ChatClient client = new(model: "gpt-5.2", apiKey: openai_key);
            ChatCompletion completion = client.CompleteChat(content.Request);
            Console.WriteLine($"[ASSISTANT]: {completion.Content[0].Text}");
            result = completion.Content[0].Text;

            ImageClient imageclient = new("dall-e-3", openai_key);
            string prompt = "Genera un'immagine relativa al luogo in cui si svolge la storia che segue: " + result;

            ImageGenerationOptions options = new()
            {
                Quality = GeneratedImageQuality.High,
                Size = GeneratedImageSize.W1792xH1024,
                Style = GeneratedImageStyle.Vivid,
                ResponseFormat = GeneratedImageFormat.Bytes
            };

            OpenAI.Images.GeneratedImage image = imageclient.GenerateImage(prompt, options);
            BinaryData bytes = image.ImageBytes;
            using FileStream stream = System.IO.File.OpenWrite($"openai_{Guid.NewGuid()}.png");
            bytes.ToStream().CopyTo(stream);
        }
        catch (Exception ex)
        {
            return StatusCode(StatusCodes.Status409Conflict, ex.Message);
        }
        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<string>() { Data = result });
    }

    /// <summary>
    /// Test story creation
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost("TestStoryCreationGemini")]
    public async Task<IActionResult> TestStoryCreationGemini([FromBody] CreateStoryDTO content)
    {
        string result = string.Empty;
        try
        {
            //retrieve apikey from settings (appsettings.json)
            string gemini_apiKey = _AISettings.GetSection("GoogleAI_APIKey").Value!;

            var googleAI = new GoogleAi(gemini_apiKey);
            var available_models = await googleAI.ListModelsAsync();

            var model = googleAI.CreateGenerativeModel("models/gemini-2.5-flash");
            var response = await model.GenerateContentAsync(content.Request);
            Console.WriteLine(response.Text());
            result = response.Text();

            //var imagemodel = googleAI.CreateImageModel("models/gemini-2.0-flash-lite-preview-02-05");
            ////string prompt = "Genera un'immagine relativa al luogo in cui si svolge la storia che segue: " + result;
            //string prompt = "Genera un'immagine ";
            //var image = await imagemodel.GenerateImagesAsync(prompt);
            //var imageBytes = Convert.FromBase64String(image.Predictions[0].BytesBase64Encoded);
            //await System.IO.File.WriteAllBytesAsync($"gemini_{Guid.NewGuid()}.png", imageBytes);

            //var imagemodel = new GenerativeModel(
            //    model: "gemini-1.5-flash",
            //    apiKey: gemini_apiKey
            //);

            //var prompt = """
            //    A futuristic Italian city at sunset,
            //    cinematic lighting, ultra detailed,
            //    wide angle, photorealistic
            //    """;

            //var imageresponse = await imagemodel.GenerateContentAsync(prompt);
            //var imagePart = imageresponse.Candidates
            //   .SelectMany(c => c.Content.Parts)
            //   .FirstOrDefault(p => p.InlineData != null);

            //var imageBytes = Convert.FromBase64String(imagePart.InlineData.Data);

            //await System.IO.File.WriteAllBytesAsync("output.png", imageBytes);
        }
        catch (Exception ex)
        {
            return StatusCode(StatusCodes.Status409Conflict, ex.Message);
        }
        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<string>() { Data = result });
    }

    /// <summary>
    /// Start story by event id
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost("StartStory")]
    public async Task<IActionResult> StartStory([FromBody] StartStoryDTO content)
    {
        //check is other stories exists for this event
        var old_stories = _ctx.Stories.Where(x => x.EventId == content.EventId);
        if(!content.ForceOverwrite ?? false && old_stories.Any())
            return StatusCode(StatusCodes.Status409Conflict, "Another story exists for this EventId; add parameter ForceOverwrite : true to overwrite previous stories");

        //retrieve event details
        var curr_event = _ctx.Events.FirstOrDefault(x => x.Id == content.EventId);
        if (curr_event == null)
            return StatusCode(StatusCodes.Status409Conflict, "EventId not found");

        //retrieve usereventcharacter details
        var havenumplayers = _ctx.eventusercharacter.Where(x => x.EventId == content.EventId).Count() == curr_event.PlayersNumber;
        if (!havenumplayers)
            return StatusCode(StatusCodes.Status409Conflict, $"You need at least {curr_event.PlayersNumber} players to start the event");

        //retrieve apikey from settings (appsettings.json)
        string gemini_apiKey = _AISettings.GetSection("GoogleAI_APIKey").Value!;

        //generate common prompt
        string genre = GetEventGenre(curr_event.EventGenre);
        string type = GetEventType(curr_event.EventType);
        string level = GetEventLevel(curr_event.EventLevel);
        string prompt = $"Sei un dungeon master, devi creare una storia. \r\n" +
            $"La storia si intitola {curr_event.Title}.\r\nLa storia si basa su {curr_event.Description}.\r\n" +
            $"La storia è di tipo {genre}. Il tipo di storia si basa su {type}.\r\n" +
            $"Il livello dei giocatori è {level}.\r\n" +
            $"Ci sono {curr_event.PlayersNumber} giocatori. " +
            $"L'avventura si svolge a turni come da manuale allegato.\r\n" +
            $"Parti scrivendo l'inizio della storia.";

        //retrieve characters details
        int icharacternumber = 1;
        var curr_rel = _ctx.eventusercharacter.Where(x => x.EventId == content.EventId).ToList();
        foreach (var eventuserchar in curr_rel)
        {
            var curr_character = _ctx.Characters.FirstOrDefault(x => x.Id == eventuserchar.CharacterId);
            if(curr_character != null)
            {
                //deserialize character stats
                var stats = JsonConvert.DeserializeObject<DnDCharacter>(curr_character.Stats); 
                if(stats.Identity == null)
                    prompt += $"\r\nIl giocatore n. {icharacternumber} ha queste caratteristiche {curr_character.Stats}";
                else
                    prompt += $"\r\nIl giocatore n. {icharacternumber} si chiama {stats.Identity.Name} e ha queste caratteristiche {curr_character.Stats}";
                icharacternumber++;
            }
        }

        //Create prompt for generative AI
        string result = string.Empty;
        try
        {
            var googleAI = new GoogleAi(gemini_apiKey);
            var model = googleAI.CreateGenerativeModel("models/gemini-2.5-flash");
            //add the url of the rules book
            string fileUri = _AISettings.GetSection("D_D_ManualUri").Value!;
            string mimeType = _AISettings.GetSection("D_D_ManualMimeType").Value!;
            //send D&D rules and the prompt
            //var response = await model.GenerateContentAsync(prompt, fileUri, mimeType);
            //send only the prompt
            var response = await model.GenerateContentAsync(prompt);
            Console.WriteLine(response.Text());
            result = response.Text();

            //if ForceOverwrite, delete previous story
            if (content.ForceOverwrite ?? false)
            {
                _ctx.Stories.RemoveRange(old_stories);
                _ctx.SaveChanges();
            }

            //Save initial request; retrieve first user setted as DM
            var dm_userid = _ctx.Users.FirstOrDefault(x => x.IsDM ?? false).Id;
            _ctx.Stories.Add(new Story()
            {
                EventId = curr_event.Id,
                Order = 0,
                UserId = dm_userid,
                Text = prompt,
                CreatedOn = DateTime.Now,
                LastUpdatedOn = DateTime.Now,
            });
            //save story
            _ctx.Stories.Add(new Story()
            {
                EventId = content.EventId,
                Order = 1,
                UserId = dm_userid,
                Text = result,
                CreatedOn = DateTime.Now,
                LastUpdatedOn = DateTime.Now,
            });
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            return StatusCode(StatusCodes.Status409Conflict, ex.Message);
        }
        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<string>() { Data = result });
    }

    /// <summary>
    /// Reply to a story
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost("ReplyToStory")]
    public async Task<IActionResult> ReplyToStory([FromBody] ReplyToStoryDTO content)
    {
        //check is story exists for this event
        var old_story_contents = _ctx.Stories.Where(x => x.EventId == content.EventId).OrderBy(x => x.Order).ToList();
        if (old_story_contents.Count == 0)
            return StatusCode(StatusCodes.Status409Conflict, "No story started for this EventId; use StartStory method");

        //check if character exists for this story/event
        var character = _ctx.eventusercharacter.Include(x => x.Character).FirstOrDefault(x => x.EventId == content.EventId && x.CharacterId == content.CharacterId);
        if (character == null)
            return StatusCode(StatusCodes.Status409Conflict, "Character id not found for this event");

        //retrieve apikey from settings (appsettings.json)
        string gemini_apiKey = _AISettings.GetSection("GoogleAI_APIKey").Value!;

        //Create prompt for AI
        string result = string.Empty;
        try
        {
            //WRITE CHARACTER RESPONSE
            var stats = JsonConvert.DeserializeObject<DnDCharacter>(character.Character.Stats);
            string player_request = $"Il giocatore {stats.Identity.Name} dice: {content.Request}";
            //get max order
            var order = _ctx.Stories.Where(x => x.EventId == content.EventId).Max(x => x.Order) + 1;
            //save story
            _ctx.Stories.Add(new Story()
            {
                EventId = content.EventId,
                Order = order,
                UserId = character.UserId,
                Text = player_request,
                CreatedOn = DateTime.Now,
                LastUpdatedOn = DateTime.Now,
            });

            var googleAI = new GoogleAi(gemini_apiKey);
            var model = googleAI.CreateGenerativeModel("models/gemini-2.5-flash");
            GenerateContentRequest request = new();
            //add old contest
            foreach (var item in old_story_contents)
                request.AddText(item.Text);
            //add new character request
            request.AddText(player_request);
            var response = await model.GenerateContentAsync(request);
            Console.WriteLine(response.Text());
            result = response.Text();

            //WRITE DM RESPONSE
            //save story
            _ctx.Stories.Add(new Story()
            {
                EventId = content.EventId,
                Order = order++,
                UserId = _ctx.Users.FirstOrDefault(x => x.IsDM ?? false).Id,    //retrieve first user setted as DM
                Text = result,
                CreatedOn = DateTime.Now,
                LastUpdatedOn = DateTime.Now,
            });
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            return StatusCode(StatusCodes.Status409Conflict, ex.Message);
        }
        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<string>() { Data = result });
    }

    private string GetEventGenre(Event.Genre genre)
    {
        switch (genre)
        {
            case Event.Genre.Horror:
                return "Horror";
            case Event.Genre.Adventure:
                return "Avventura";
            case Event.Genre.Romance:
                return "Romantica";
            case Event.Genre.Mistery:
                return "Mistero";
            case Event.Genre.SciFi:
                return "SciFi";
            default:
                return "Generico";
        }
    }
    private string GetEventType(Event.Type type)
    {
        switch (type)
        {
            case Event.Type.D_D:
                return "D&D";
            case Event.Type.CallOfCthuhlu:
                return "Call Of Cthuhlu";
            case Event.Type.VampireTheMasquerade:
                return "Vampire The Masquerade";
            default:
                return "Generico";
        }
    }
    private string GetEventLevel(Event.Level level)
    {
        switch (level)
        {
            case Event.Level.Beginner:
                return "Principiante";
            case Event.Level.Intermediate:
                return "Intermedio";
            case Event.Level.Advanced:
                return "Avanzato";
            case Event.Level.Pro:
                return "Pro";
            default:
                return "Generico";
        }
    }

    /// <summary>
    /// Retrieve a Story by id
    /// </summary>
    /// <param name="id">Story id</param>
    /// <returns>Story info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("{id}")]
    public async Task<IActionResult> Get(long id)
    {
        //Retrieve item
        var item = _ctx.Stories.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Story>() { Data = item });
    }

    /// <summary>
    /// Retrieve all Stories
    /// </summary>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpGet("GetAll")]
    public async Task<IActionResult> GetAll()
    {
        //Retrieve all items
        var items = _ctx.Stories.ToList();

        return StatusCode(StatusCodes.Status200OK, new APIBaseResponseListEntityDTO<Story>() { Data = items });
    }

    /// <summary>
    /// Update Story by id
    /// </summary>
    /// <param name="id">Story id</param>
    /// <param name="toupdate">New Story data</param>
    /// <returns>Story info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPut("{id}")]
    public async Task<IActionResult> Update(long id, StoryDTO toupdate)
    {
        //check if user exists
        if (!string.IsNullOrEmpty(toupdate.UserId))
        {
            var user = _ctx.Users.SingleOrDefault(x => x.Id == toupdate.UserId);
            if (user != null)
                return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "UserId not found", severity = ErrorMessage.Severity.Error }] });
        }

        //check if user exists
        if (toupdate.EventId != null)
        {
            var ev = _ctx.Events.SingleOrDefault(x => x.Id == toupdate.EventId);
            if (ev != null)
                return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "EventId not found", severity = ErrorMessage.Severity.Error }] });
        }

        //Retrieve item
        var item = _ctx.Stories.SingleOrDefault(x => x.Id == id);
        if (item == null)
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "Item not found", severity = ErrorMessage.Severity.Error }] });

        try
        {
            if (!string.IsNullOrEmpty(toupdate.Text)) item.Text = toupdate.Text;
            if (!string.IsNullOrEmpty(toupdate.UserId)) item.UserId = toupdate.UserId;
            if (toupdate.EventId != null) item.EventId = toupdate.EventId ?? 0;
            if (toupdate.Order != null) item.Order = toupdate.Order ?? 0;
            item.LastUpdatedOn = DateTime.UtcNow;
            item = _ctx.Stories.Update(item).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Story>() { Data = item });
    }

    /// <summary>
    /// Create new Story
    /// </summary>
    /// <param name="tocreate">Story data</param>
    /// <returns>Story info</returns>
    [Authorize(Roles = $"{ApplicationDbContext.RoleAdmin},{ApplicationDbContext.RoleUser}")]
    [HttpPost]
    public async Task<IActionResult> Create(StoryDTO tocreate)
    {
        Story story = new();
        try
        {
            //check if user exists
            var user = _ctx.Users.SingleOrDefault(x => x.Id == tocreate.UserId);
            if (user != null)
                return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "UserId not found", severity = ErrorMessage.Severity.Error }] });

            //check if user exists
            var ev = _ctx.Events.SingleOrDefault(x => x.Id == tocreate.EventId);
            if (ev != null)
                return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = "EventId not found", severity = ErrorMessage.Severity.Error }] });

            story = new()
            {
                Id = 0,
                EventId = tocreate.EventId ?? 0,
                UserId = tocreate.UserId,
                Text = tocreate.Text,
                Order = tocreate.Order ?? 0,
                CreatedOn = DateTime.UtcNow,
                LastUpdatedOn = DateTime.UtcNow
            };
            story = _ctx.Stories.Add(story).Entity;
            _ctx.SaveChanges();
        }
        catch (Exception ex)
        {
            _logger.Log(LogLevel.Error, ex.Message, ex);
            return BadRequest(new ApiBaseResponseDto() { ErrorMessages = [new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error }] });
        }

        return StatusCode(StatusCodes.Status200OK, new ApiBaseResponseEntityDto<Story>() { Data = story });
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
        var item = _ctx.Stories.SingleOrDefault(x => x.Id == id);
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