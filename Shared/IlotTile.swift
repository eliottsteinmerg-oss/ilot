import SwiftUI

struct IlotTile: View {
    let title: String
    let symbol: String
    let color: Color
    var size: CGFloat = 38

    var body: some View {
        VStack(spacing: 3) {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(color.gradient)
                .frame(width: size, height: size)
                .overlay {
                    Image(systemName: symbol)
                        .font(.system(size: size * 0.46, weight: .semibold))
                        .foregroundStyle(.white)
                }
            Text(title)
                .font(.system(size: size * 0.29, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

let ilotColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)
