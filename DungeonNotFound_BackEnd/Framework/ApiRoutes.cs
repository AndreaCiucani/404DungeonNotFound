namespace _404DungeonNotFound.Framework
{
    public static class ApiRoutes
    {
        private const string root = "api";
        private const string Version = "1";
        public const string BasePrefix = root + "/v" + Version;
        public const string BaseController = BasePrefix + "/[controller]";
    }
}
