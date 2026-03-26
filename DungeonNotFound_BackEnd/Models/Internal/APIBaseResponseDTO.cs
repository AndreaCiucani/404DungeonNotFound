using _404DungeonNotFound.Models.DTO;
using System.Runtime.Serialization;

namespace _404DungeonNotFound.Controllers;

[DataContract]
public class ApiBaseResponseDto
{
    [DataMember]
    public int StatusCode { get; set; } = StatusCodes.Status200OK;

    [DataMember]
    public List<ErrorMessage> ErrorMessages { get; set; } = [];

    public ApiBaseResponseDto() { }

    public ApiBaseResponseDto(int statuscode, Exception? ex = null)
    {
        if (ex != null)
            ErrorMessages.Add(new ErrorMessage() { message = ex.Message, severity = ErrorMessage.Severity.Error });

        StatusCode = statuscode;
    }
}