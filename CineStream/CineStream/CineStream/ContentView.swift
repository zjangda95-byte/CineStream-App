import SwiftUI
import AVKit

struct ContentView: View {
    @StateObject private var parser = StreamParser()
    @State private var portalURL: String = "https://cinejoy.pk"
    @State private var customStreamURL: String = ""
    @State private var selectedStream: StreamItem?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 30) {
                Text("CineStream")
                    .font(.largeTitle)
                    .bold()

                // Portal & Direct Stream Controls
                HStack(spacing: 20) {
                    TextField("Portal or Stream URL (.m3u8 / .mp4)", text: $portalURL)
                        .frame(maxWidth: 700)

                    Button("Load / Scan") {
                        Task {
                            await parser.loadFromPortal(urlString: portalURL)
                        }
                    }
                }

                HStack(spacing: 20) {
                    TextField("Paste direct .m3u8 or .mp4 link to play immediately", text: $customStreamURL)
                        .frame(maxWidth: 700)

                    Button("Play Direct URL") {
                        let trimmed = customStreamURL.trimmingCharacters(in: .whitespacesAndNewlines)
                        if let url = URL(string: trimmed) {
                            selectedStream = StreamItem(title: "Custom Stream", url: url)
                        }
                    }
                    .disabled(customStreamURL.isEmpty)
                }

                if parser.isLoading {
                    ProgressView(parser.statusMessage)
                } else {
                    Text(parser.statusMessage)
                        .foregroundColor(.secondary)
                        .font(.callout)
                }

                // Streams Grid
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 30)], spacing: 30) {
                        ForEach(parser.streams) { item in
                            Button {
                                selectedStream = item
                            } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    Image(systemName: "play.rectangle.fill")
                                        .font(.system(size: 48))
                                        .foregroundColor(.blue)
                                    Text(item.title)
                                        .font(.headline)
                                        .lineLimit(1)
                                    Text(item.url.absoluteString)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                        }
                    }
                }
            }
            .padding(50)
            .fullScreenCover(item: $selectedStream) { stream in
                VideoPlayerView(url: stream.url)
            }
            .task {
                await parser.loadFromPortal(urlString: portalURL)
            }
        }
    }
}

struct VideoPlayerView: View {
    let url: URL
    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .ignoresSafeArea()
            .onAppear {
                let avPlayer = AVPlayer(url: url)
                self.player = avPlayer
                avPlayer.play()
            }
            .onDisappear {
                player?.pause()
                player = nil
            }
    }
}
