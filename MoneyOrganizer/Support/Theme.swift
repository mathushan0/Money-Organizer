import SwiftUI

/// The cartoon look shared by every screen: cream paper, chunky ink outlines,
/// offset shadows, bold rounded type and a handful of bright colours.
enum Theme {
    static let ink = Color(hex: 0x241B4B)
    static let inkSoft = Color(hex: 0x241B4B).opacity(0.62)
    static let cream = Color(hex: 0xFFF3D9)
    static let card = Color.white

    static let yellow = Color(hex: 0xFFC93C)
    static let coral = Color(hex: 0xFF6B57)
    static let mint = Color(hex: 0x2EC4A0)
    static let sky = Color(hex: 0x4DA8FF)
    static let grape = Color(hex: 0x7C5CFF)
    static let pink = Color(hex: 0xFF93B8)
    static let lime = Color(hex: 0xA8E063)

    static let outline: CGFloat = 3
    static let corner: CGFloat = 24
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

extension Font {
    /// Big chunky headline face (rounded, heavy).
    static func cartoon(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }

    /// Body / label face (rounded, bold-ish).
    static func roundedBody(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Cards

/// White (or coloured) sticker card: thick ink border and an offset ink shadow.
struct CartoonCard: ViewModifier {
    var fill: Color = Theme.card
    var corner: CGFloat = Theme.corner

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        return content
            .background(shape.fill(fill))
            .overlay(shape.strokeBorder(Theme.ink, lineWidth: Theme.outline))
            .background(shape.fill(Theme.ink).offset(y: 5))
            .padding(.bottom, 5)
    }
}

extension View {
    func cartoonCard(fill: Color = Theme.card, corner: CGFloat = Theme.corner) -> some View {
        modifier(CartoonCard(fill: fill, corner: corner))
    }
}

extension View {
    /// Clears the system list chrome so each row is just a cartoon card on the cream page.
    func cartoonListRow() -> some View {
        self
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 6, leading: 18, bottom: 6, trailing: 18))
    }
}

// MARK: - Buttons

/// Chunky push-button: bright fill, ink border, shadow that squashes when pressed.
struct CartoonButtonStyle: ButtonStyle {
    var fill: Color = Theme.yellow
    var foreground: Color = Theme.ink

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return configuration.label
            .font(.roundedBody(17, weight: .heavy))
            .foregroundStyle(foreground)
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background(shape.fill(fill))
            .overlay(shape.strokeBorder(Theme.ink, lineWidth: Theme.outline))
            .background(shape.fill(Theme.ink).offset(y: configuration.isPressed ? 1 : 5))
            .padding(.bottom, 5)
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// Small pill chip used for suggestions and term pickers.
struct ChipButton: View {
    let title: String
    var fill: Color = Theme.card
    var isSelected: Bool = false
    var compact: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.roundedBody(compact ? 14 : 15, weight: .heavy))
                .foregroundStyle(isSelected ? .white : Theme.ink)
                .padding(.vertical, compact ? 7 : 8)
                .padding(.horizontal, compact ? 9 : 14)
                .background(
                    Capsule().fill(isSelected ? Theme.grape : fill)
                )
                .overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Screen pieces

/// Round icon badge that sits next to each screen title.
struct IconBadge: View {
    let symbol: String
    var fill: Color = Theme.yellow
    var size: CGFloat = 58

    var body: some View {
        let shape = Circle()
        return ZStack {
            shape.fill(fill)
            shape.strokeBorder(Theme.ink, lineWidth: Theme.outline)
            Image(systemName: symbol)
                .font(.system(size: size * 0.44, weight: .black))
                .foregroundStyle(Theme.ink)
        }
        .frame(width: size, height: size)
        .background(shape.fill(Theme.ink).offset(y: 4))
        .padding(.bottom, 4)
    }
}

/// Title block at the top of every tab.
struct ScreenHeader: View {
    let symbol: String
    let title: String
    let subtitle: String
    var fill: Color = Theme.yellow

    var body: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: symbol, fill: fill)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.cartoon(32))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.roundedBody(15, weight: .medium))
                    .foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 6)
    }
}

/// Label above a value: small heavy caps, slightly spaced.
struct CardLabel: View {
    let text: String
    var color: Color = Theme.inkSoft

    init(_ text: String, color: Color = Theme.inkSoft) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .kerning(1.2)
            .foregroundStyle(color)
    }
}

/// A rounded money input: £ on the left, a field, an optional caption on the right.
struct MoneyField: View {
    let symbol: String
    @Binding var text: String
    var suffix: String = ""
    var identifier: String
    var fill: Color = Theme.cream
    var large: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Text(symbol)
                .font(.cartoon(large ? 26 : 19))
                .foregroundStyle(Theme.ink.opacity(0.55))
            TextField("0", text: $text)
                .keyboardType(.decimalPad)
                .font(.cartoon(large ? 26 : 19))
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier(identifier)
            if !suffix.isEmpty {
                Text(suffix)
                    .font(.roundedBody(14, weight: .medium))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, large ? 10 : 8)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(fill))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.ink, lineWidth: 2.5))
    }
}

/// Thin progress track used for goals and payoff progress.
struct ChunkyProgressBar: View {
    let progress: Double
    var fill: Color = Theme.mint
    var track: Color = Theme.ink.opacity(0.12)

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(fill)
                    .frame(width: max(0, min(1, progress)) * geo.size.width)
            }
            .overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2.5))
        }
        .frame(height: 18)
    }
}

/// Artist: the little face that cheers results on. A plain text glyph so it stays crisp.
struct Cheer: View {
    let text: String
    var size: CGFloat = 34

    var body: some View {
        Text(text)
            .font(.system(size: size))
            .accessibilityHidden(true)
    }
}
