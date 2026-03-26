using System.Runtime.Serialization;

namespace _404DungeonNotFound.Models.DTO;

[DataContract]
public class ApiBaseResponseEntityDto<TEntity> : ApiBaseResponseDto
{
    [DataMember]

    public TEntity? Data { get; set; }
}