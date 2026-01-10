import SwiftUI

struct SendActionButton: View {
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(ChatDesignTokens.Colors.voiceButton)
                    .frame(width: 44, height: 44)
                
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SendActionButton(onTap: {})
        .padding()
        .background(ChatDesignTokens.Colors.background)
}
