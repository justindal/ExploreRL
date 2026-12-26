import SwiftUI

/// Opens the share sheet as soon as a video is ready.
struct WatchVideoSharing: ViewModifier {
    let video: WatchVideoViewModel

    func body(content: Content) -> some View {
        content
            #if os(iOS)
                .sheet(isPresented: isPresented(video.url != nil)) {
                    if let url = video.url {
                        SessionShareSheet(url: url)
                            .presentationDetents([.medium, .large])
                    }
                }
            #else
                .onChange(of: video.url) { _, url in
                    guard let url else { return }
                    SessionSharePresenter.present(url: url)
                    video.dismiss()
                }
            #endif
            .alert("The video couldn't be made", isPresented: isPresented(video.failure != nil)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(video.failure ?? "")
            }
    }

    private func isPresented(_ value: Bool) -> Binding<Bool> {
        Binding(get: { value }, set: { if !$0 { video.dismiss() } })
    }
}
