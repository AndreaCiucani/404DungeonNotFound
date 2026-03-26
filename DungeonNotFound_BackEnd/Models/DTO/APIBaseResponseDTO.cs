using System.Runtime.Serialization;
using static _404DungeonNotFound.Models.DTO.ErrorMessage;

namespace _404DungeonNotFound.Models.DTO;

public class Pagination
{
    public int PageSize { get; set; }
    public int CurrentPage { get; set; }
    public int PageCount { get; set; }
    public int TotalCount { get; set; }
}

[DataContract]
public class ApiBaseResponseDto
{
    [DataMember]
    public Pagination? Pagination { get; set; } = null;

    [DataMember]
    public int StatusCode { get; set; } = StatusCodes.Status200OK;

    [DataMember]
    public List<ErrorMessage> ErrorMessages { get; set; } = [];

    public ApiBaseResponseDto() { }

    public ApiBaseResponseDto(int statuscode, Pagination? pagination = null, Exception? ex = null, Severity severity = Severity.Information)
    {
        if (ex != null)
            ErrorMessages.Add(new ErrorMessage() { message = ex.Message, severity = severity, stackTrace = ex.StackTrace });

        Pagination = pagination;
        StatusCode = statuscode;
    }
}