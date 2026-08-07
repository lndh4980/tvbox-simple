import SwiftUI

struct HomeView: View {
    @ObservedObject private var service = TVBoxService.shared
    @State private var selectedCategory: String = "全部"
    @State private var searchText = ""
    @State private var showingPlayer = false
    @State private var selectedChannel: Channel?

    var filteredChannels: [Channel] {
        let base = service.allChannels
        if searchText.isEmpty { return base }
        return base.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    TextField("搜索频道...", text: $searchText)
                        .textFieldStyle(.plain)
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding(10)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.top, 8)

                if service.isLoading {
                    Spacer()
                    ProgressView("加载中...")
                    Spacer()
                } else if service.errorMessage != nil {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.orange)
                        Text("加载失败，请检查配置地址")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else if service.allChannels.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "tv")
                            .font(.system(size: 48))
                            .foregroundColor(.gray)
                        Text("暂无频道")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("请先在设置中输入配置地址")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ], spacing: 12) {
                            ForEach(filteredChannels, id: \.key) { channel in
                                ChannelCell(channel: channel)
                                    .onTapGesture {
                                        selectedChannel = channel
                                        showingPlayer = true
                                    }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("TVBox")
            .fullScreenCover(isPresented: $showingPlayer) {
                if let channel = selectedChannel {
                    PlayerView(channel: channel)
                }
            }
        }
    }
}

struct ChannelCell: View {
    let channel: Channel
    @State private var logoImage: UIImage?

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray5))
                    .aspectRatio(16/9, contentMode: .fit)

                if let img = logoImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "tv.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.gray)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text(channel.name)
                .font(.caption)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .foregroundColor(.primary)
        }
        .onAppear {
            loadLogo()
        }
    }

    private func loadLogo() {
        guard let url = URL(string: channel.url), !channel.url.isEmpty else { return }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            if let data = data, let image = UIImage(data: data) {
                DispatchQueue.main.async {
                    self.logoImage = image
                }
            }
        }.resume()
    }
}
