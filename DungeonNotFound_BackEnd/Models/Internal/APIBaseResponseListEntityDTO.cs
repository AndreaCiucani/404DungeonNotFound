using System.Runtime.Serialization;

namespace _404DungeonNotFound.Controllers;

[DataContract]
public class APIBaseResponseListEntityDTO<TEntity> : ApiBaseResponseDto
{
    [DataMember]

    public required List<TEntity> Data { get; set; }
}