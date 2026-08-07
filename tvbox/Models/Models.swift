import Foundation

// MARK: - TVBox JSON Config Models

struct TVBoxConfig: Codable {
    let urls: [String]?

    enum CodingKeys: String, CodingKey {
        case urls
    }
}

struct Channel: Codable, Identifiable, Hashable {
    let name: String
    let url: String
    let id: String

    var key: String { "\(name)-\(id)" }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.url = try container.decodeIfPresent(String.self, forKey: .url) ?? ""
        self.id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(url, forKey: .url)
        try container.encode(id, forKey: .id)
    }

    enum CodingKeys: String, CodingKey {
        case name, url, id
    }
}

struct ChannelCategory: Codable, Identifiable, Hashable {
    let name: String
    let id: String
    let channels: [Channel]

    var key: String { "\(name)-\(id)" }

    // Normal initializer
    init(name: String, id: String, channels: [Channel]) {
        self.name = name
        self.id = id
        self.channels = channels
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        // Handle both "list" and "channels" keys
        if let channels = try? container.decode([Channel].self, forKey: .channels) {
            self.channels = channels
        } else if let list = try? container.decode([Channel].self, forKey: .list) {
            self.channels = list
        } else {
            self.channels = []
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(id, forKey: .id)
        try container.encode(channels, forKey: .channels)
    }

    enum CodingKeys: String, CodingKey {
        case name, id, channels, list
    }
}

struct MovieCategory: Codable, Identifiable, Hashable {
    let name: String
    let id: Int
    let channels: [Channel]?

    var key: String { "\(name)-\(id)" }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        self.channels = try? container.decode([Channel].self, forKey: .channels)
    }

    enum CodingKeys: String, CodingKey {
        case name, id, channels
    }
}

// MARK: - Vod Models (Movie/Series)

struct VodConfig: Codable {
    let urls: [String]?
    let classes: [VodClass]?
    let last: [VodClass]?

    enum CodingKeys: String, CodingKey {
        case urls, classes, last
    }
}

struct VodClass: Codable, Identifiable, Hashable {
    let typeName: String
    let typeId: Int

    var id: Int { typeId }
    var name: String { typeName }

    enum CodingKeys: String, CodingKey {
        case typeName
        case typeId
    }
}

struct VodDetail: Codable {
    let list: [VodItem]?
    let dramaList: [VodItem]?

    enum CodingKeys: String, CodingKey {
        case list, dramaList
    }
}

struct VodItem: Codable, Identifiable, Hashable {
    let vodId: String
    let vodName: String
    let vodPic: String?
    let vodRemarks: String?
    let vodContent: String?
    let vodPlayFrom: String?
    let vodPlayUrl: String?

    var id: String { vodId }
    var name: String { vodName }
    var pic: String { vodPic ?? "" }
    var remark: String { vodRemarks ?? "" }

    // Parse play sources and episodes
    var playSources: [(name: String, urls: [String])] {
        guard let playFrom = vodPlayFrom,
              let playUrl = vodPlayUrl,
              !playFrom.isEmpty, !playUrl.isEmpty else { return [] }

        let sources = playFrom.components(separatedBy: "$$$")
        let episodes = playUrl.components(separatedBy: "$$$")

        var result: [(String, [String])] = []
        for (index, source) in sources.enumerated() {
            let urls = episodes.indices.contains(index)
                ? episodes[index].components(separatedBy: "#").compactMap { ep -> String? in
                    let parts = ep.components(separatedBy: "$")
                    return parts.count >= 2 ? "\(parts[0])$\(parts[1])" : nil
                } : []
            result.append((source, urls))
        }
        return result
    }

    // Quick parse: first source episodes
    var firstSourceEpisodes: [(name: String, url: String)] {
        guard let playUrl = vodPlayUrl, !playUrl.isEmpty else { return [] }
        return playUrl.components(separatedBy: "#").compactMap { ep in
            let parts = ep.components(separatedBy: "$")
            guard parts.count >= 2 else { return nil }
            return (name: parts[0], url: parts[1])
        }
    }

    enum CodingKeys: String, CodingKey {
        case vodId, vodName, vodPic, vodRemarks, vodContent
        case vodPlayFrom, vodPlayUrl
    }
}
