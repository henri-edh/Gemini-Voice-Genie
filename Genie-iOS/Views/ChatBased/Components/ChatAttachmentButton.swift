import SwiftUI

struct ChatAttachmentButton: View {
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .medium))
                .foregroundColor(ChatDesignTokens.Colors.attachmentButton)
                .frame(width: ChatDesignTokens.Layout.minButtonSize, height: ChatDesignTokens.Layout.minButtonSize)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ChatAttachmentButton(onTap: {})
        .padding()
        .background(ChatDesignTokens.Colors.background)
}
