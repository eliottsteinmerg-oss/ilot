import SwiftUI

struct IlotTile: View {
    let title: String
    let symbol: String
    let color: String
    var size: CGFloat = 40

    var body: some View {
        VStack(spacing: 2) {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(IlotMenu.color(color).gradient)
                .frame(width: size, height: size)
                .overlay {
                    Image(systemName: symbol)
                        .font(.system(size: size * 0.48, weight: .semibold))
                        .foregroundStyle(.white)
                }
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(height: 12)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}
