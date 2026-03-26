using _404DungeonNotFound.Models.Internal;
using System.ComponentModel;

namespace _404DungeonNotFound.Models.DTO
{
    public class ErrorMessage : IDisposable
    {
        public enum Severity
        {
            [Description("WRN")]
            Warning = 0,
            [Description("ERR")]
            Error = 1,
            [Description("SUC")]
            Success = 2,
            [Description("INF")]
            Information = 3
        }

        public Errors errorcode { get; set; }
        public string message { get; set; }
        public Severity severity { get; set; }
        public string? stackTrace { get; set; }

        public void Dispose() { }
    }
}