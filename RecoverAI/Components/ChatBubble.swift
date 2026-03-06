import SwiftUI

struct ChatBubble: View {
    let message: Message

    var body: some View {
        HStack {
            if message.isFromUser { Spacer(minLength: 60) }

            Text(message.content)
                .padding(12)
                .background(
                    message.isFromUser
                        ? AnyShapeStyle(AppTheme.accentGradient)
                        : AnyShapeStyle(Color(.systemGray5))
                )
                .foregroundStyle(message.isFromUser ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 16))

            if !message.isFromUser { Spacer(minLength: 60) }
        }
    }
}
