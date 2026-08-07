import SwiftUI
import MobileVLCKit

struct PlayerView: View {
    let channel: Channel
    @Environment(\.dismiss) private var dismiss
    @State private var isPlaying = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VLCPlayerView(url: channel.url, onStatusChange: { playing in
                isPlaying = playing
            })
            .ignoresSafeArea()

            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding(12)
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                    Spacer()
                }
                .padding()

                Spacer()

                // Channel info overlay
                VStack(spacing: 4) {
                    Text(channel.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    if !isPlaying && errorMessage == nil {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    }

                    if let err = errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(8)
                            .background(Color.black.opacity(0.7))
                            .cornerRadius(8)
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .statusBarHidden()
    }
}

struct VLCPlayerView: UIViewControllerRepresentable {
    let url: String
    let onStatusChange: (Bool) -> Void

    func makeUIViewController(context: Context) -> VLCPlayerViewController {
        let vc = VLCPlayerViewController()
        vc.url = url
        vc.onStatusChange = onStatusChange
        return vc
    }

    func updateUIViewController(_ uiViewController: VLCPlayerViewController, context: Context) {
        // No update needed
    }
}

class VLCPlayerViewController: UIViewController, VLCMediaPlayerDelegate {
    var url: String = ""
    var onStatusChange: ((Bool) -> Void)?

    private var mediaPlayer: VLCMediaPlayer?
    private var videoView: UIView?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupVideoView()
        setupPlayer()
    }

    private func setupVideoView() {
        let v = UIView(frame: view.bounds)
        v.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        v.backgroundColor = .black
        view.addSubview(v)
        videoView = v
    }

    private func setupPlayer() {
        guard let videoView = videoView,
              let media = VLCMedia(url: URL(string: url) ?? URL(string: "http://example.com")!) else { return }

        let player = VLCMediaPlayer()
        player.delegate = self
        player.drawable = videoView
        player.media = media

        // Set options for streaming
        media?.addOptions([
            "network-caching": 1000,
            "rtsp-tcp": true,
            "live-caching": 300,
            "file-caching": 1000
        ])

        mediaPlayer = player
        player.play()
    }

    func mediaPlayerStateChanged(_ aNotification: Notification) {
        guard let player = mediaPlayer else { return }
        DispatchQueue.main.async {
            switch player.state {
            case .playing:
                self.onStatusChange?(true)
            case .error, .ended, .failed:
                self.onStatusChange?(false)
            default:
                break
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        mediaPlayer?.stop()
    }
}
