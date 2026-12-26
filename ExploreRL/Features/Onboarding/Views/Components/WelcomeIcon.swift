import SwiftUI

struct WelcomeIcon: View {
    static let size: CGFloat = 140
    static let cornerRadius: CGFloat = size * 0.26

    var body: some View {
        Color(.displayP3, red: 0.14246, green: 0.33189, blue: 0.62187)
            .overlay {
                Image(.welcomeIcon)
                    .resizable()
                    .scaledToFill()
            }
    }
}
