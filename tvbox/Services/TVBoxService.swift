import Foundation

// MARK: - TVBox API Service

class TVBoxService: ObservableObject {
    static let shared = TVBoxService()

    @Published var configURL: String = ""
    @Published var categories: [AnyHashable] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var allChannels: [Channel] = []
    @Published var movieCategories: [VodClass] = []

    private var rawChannels: [Channel] = []
    private var rawCategories: [ChannelCategory] = []

    private init() {
        // Load saved config URL
        if let saved = UserDefaults.standard.string(forKey: "configURL") {
            configURL = saved
        }
    }

    // MARK: - Fetch Config

    func fetchConfig() async {
        guard !configURL.isEmpty else {
            errorMessage = "请先输入配置地址"
            return
        }

        await MainActor.run { isLoading = true; errorMessage = nil }

        do {
            // Try multiple URL formats
            let urls = [
                configURL,
                configURL.hasPrefix("http") ? configURL : "https://\(configURL)",
                configURL.hasSuffix(".json") ? configURL : "\(configURL)/json/config.json"
            ]

            var data: Data?
            var usedURL = ""

            for urlString in urls {
                guard let url = URL(string: urlString) else { continue }
                do {
                    let (d, _) = try await URLSession.shared.data(from: url)
                    data = d
                    usedURL = urlString
                    break
                } catch {
                    continue
                }
            }

            guard let configData = data else {
                await MainActor.run { errorMessage = "无法获取配置，请检查地址" }
                await MainActor.run { isLoading = false }
                return
            }

            // Save config URL
            UserDefaults.standard.set(configURL, forKey: "configURL")

            // Try parse as TVBox (channels)
            if let parsed = try? JSONDecoder().decode(TVBoxConfig.self, from: configData),
               let urls = parsed.urls {
                await parseTVBox(urls: urls)
            }
            // Try parse as ChannelCategory list
            else if let parsed = try? JSONDecoder().decode([ChannelCategory].self, from: configData) {
                await parseCategories(parsed)
            }
            // Try parse as Channel list (flat)
            else if let parsed = try? JSONDecoder().decode([Channel].self, from: configData) {
                await parseFlatChannels(parsed)
            }
            // Try parse as VodConfig (movie)
            else if let parsed = try? JSONDecoder().decode(VodConfig.self, from: configData),
                    let vodURLs = parsed.urls {
                await parseVodConfig(urls: vodURLs, classes: parsed.classes)
            }
            else {
                await MainActor.run { errorMessage = "配置格式不支持" }
            }

        } catch {
            await MainActor.run { errorMessage = "解析失败: \(error.localizedDescription)" }
        }

        await MainActor.run { isLoading = false }
    }

    // MARK: - Parse TVBox (Channel) Format

    private func parseTVBox(urls: [String]) async {
        var allCats: [ChannelCategory] = []
        var allChans: [Channel] = []

        await withTaskGroup(of: (Int, [Channel])?.self) { group in
            for (index, url) in urls.enumerated() {
                group.addTask {
                    guard let channels = await self.fetchChannelList(url: url) else { return nil }
                    return (index, channels)
                }
            }

            var results: [(Int, [Channel])] = []
            for await result in group {
                if let r = result { results.append(r) }
            }

            results.sort { $0.0 < $1.0 }
            for (_, channels) in results {
                allChans.append(contentsOf: channels)
            }
        }

        // Create default category
        if !allChans.isEmpty {
            let defaultCat = ChannelCategory(name: "全部", id: "all", channels: allChans)
            allCats.append(defaultCat)
        }

        // Copy to local for MainActor
        let finalCats = allCats
        let finalChans = allChans

        await MainActor.run {
            self.rawCategories = finalCats
            self.allChannels = finalChans
            self.categories = finalCats
        }
    }

    private func fetchChannelList(url: String) async -> [Channel]? {
        guard let parsedURL = URL(string: url) else { return nil }

        do {
            let (data, _) = try await URLSession.shared.data(from: parsedURL)
            // Try ChannelCategory format
            if let cats = try? JSONDecoder().decode([ChannelCategory].self, from: data) {
                return cats.flatMap { $0.channels }
            }
            // Try flat Channel list
            if let chans = try? JSONDecoder().decode([Channel].self, from: data) {
                return chans
            }
        } catch {
            return nil
        }
        return nil
    }

    // MARK: - Parse Category Format

    private func parseCategories(_ cats: [ChannelCategory]) async {
        var allChans: [Channel] = []
        for cat in cats {
            allChans.append(contentsOf: cat.channels)
        }

        let finalChans = allChans
        await MainActor.run {
            self.rawCategories = cats
            self.categories = cats
            self.allChannels = finalChans
        }
    }

    // MARK: - Parse Flat Channel List

    private func parseFlatChannels(_ channels: [Channel]) async {
        let defaultCat = ChannelCategory(name: "全部", id: "all", channels: channels)

        await MainActor.run {
            self.rawCategories = [defaultCat]
            self.categories = [defaultCat]
            self.allChannels = channels
        }
    }

    // MARK: - Parse Vod (Movie) Format

    private func parseVodConfig(urls: [String], classes: [VodClass]?) async {
        await MainActor.run {
            if let classes = classes {
                self.movieCategories = classes
            }
            self.categories = classes ?? []
        }
    }

    // MARK: - Fetch Movie List

    func fetchMovieList(typeId: Int, page: Int = 1) async -> [VodItem]? {
        guard !configURL.isEmpty else { return nil }

        let baseURL = configURL.hasSuffix("/json/config.json")
            ? String(configURL.dropLast(17)) // remove /json/config.json
            : configURL

        let urlString = "\(baseURL)/api.php/provide/home?typeId=\(typeId)&page=\(page)&pagesize=50"
        guard let url = URL(string: urlString) else { return nil }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let detail = try? JSONDecoder().decode(VodDetail.self, from: data) {
                return detail.list ?? detail.dramaList ?? []
            }
        } catch {
            return nil
        }
        return nil
    }

    // MARK: - Search

    func search(query: String) async -> [VodItem]? {
        guard !configURL.isEmpty, !query.isEmpty else { return nil }

        let baseURL = configURL.hasSuffix("/json/config.json")
            ? String(configURL.dropLast(17))
            : configURL

        let urlString = "\(baseURL)/api.php/provide/search?text=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query)"
        guard let url = URL(string: urlString) else { return nil }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let detail = try? JSONDecoder().decode(VodDetail.self, from: data) {
                return detail.list ?? detail.dramaList ?? []
            }
        } catch {
            return nil
        }
        return nil
    }

    // MARK: - Search Channels

    func searchChannels(query: String) -> [Channel] {
        guard !query.isEmpty else { return allChannels }
        return allChannels.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }
}
