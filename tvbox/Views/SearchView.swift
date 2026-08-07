import SwiftUI

struct SearchView: View {
    @ObservedObject private var service = TVBoxService.shared
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var searchResults: [Channel] = []
    @State private var movieResults: [VodItem] = []
    @State private var selectedChannel: Channel?
    @State private var selectedMovie: VodItem?
    @State private var showingChannelPlayer = false
    @State private var showingMoviePlayer = false
    @State private var hasSearched = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    TextField("搜索频道/影视...", text: $searchText)
                        .textFieldStyle(.plain)
                        .onSubmit {
                            performSearch()
                        }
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

                if isSearching {
                    Spacer()
                    ProgressView("搜索中...")
                    Spacer()
                } else if searchResults.isEmpty && movieResults.isEmpty && hasSearched {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(.gray)
                        Text("没有找到相关内容")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else if !searchResults.isEmpty {
                    List(searchResults, id: \.key) { channel in
                        HStack {
                            Image(systemName: "tv.fill")
                                .foregroundColor(.blue)
                                .frame(width: 40)
                            Text(channel.name)
                                .font(.body)
                            Spacer()
                            Image(systemName: "play.fill")
                                .foregroundColor(.gray)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedChannel = channel
                            showingChannelPlayer = true
                        }
                    }
                    .listStyle(.plain)
                } else {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(.gray)
                        Text("输入关键词搜索")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
            }
            .navigationTitle("搜索")
            .fullScreenCover(isPresented: $showingChannelPlayer) {
                if let channel = selectedChannel {
                    PlayerView(channel: channel)
                }
            }
        }
    }

    private func performSearch() {
        guard !searchText.isEmpty else { return }
        hasSearched = true
        isSearching = true

        Task {
            // Search channels first
            let channels = service.searchChannels(query: searchText)
            await MainActor.run {
                searchResults = channels
                isSearching = false
            }
        }
    }
}
