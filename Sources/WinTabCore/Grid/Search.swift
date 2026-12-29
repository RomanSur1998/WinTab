import Foundation

public enum Search {
    /// Каждое слово запроса должно встретиться в названии окна или приложения.
    public static func matches(_ query: String, title: String, app: String) -> Bool {
        let haystack = title + " " + app
        return query.split(separator: " ").allSatisfy { haystack.localizedCaseInsensitiveContains($0) }
    }
}
