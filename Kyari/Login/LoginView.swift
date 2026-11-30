// xcode: set sdk=iOS

// LoginView.swift
// Ishant's sign-in screen (from the Gardening project), with a light and a dark version.
// The buttons only flip the signed-in flag for now; no account service is called yet.
import SwiftUI

/// Two colours used only on this screen.
extension Color {
    static let vanillaCream = Color(red: 0.98, green: 0.95, blue: 0.92)
    static let loginInk = Color(red: 0.12, green: 0.22, blue: 0.19)
}

/// Picks the light or dark design to match the phone's appearance setting.
struct LoginView: View {
    var onSignIn: () -> Void
    /// `colorScheme` is .light or .dark, following the phone's settings.
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if colorScheme == .dark { LoginDark(onSignIn: onSignIn) } else { LoginLight(onSignIn: onSignIn) }
    }
}

/// Light design: cream background, a drawn vine, the app name and the pixel-art plant, then the sign-in card.
struct LoginLight: View {
    var onSignIn: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.vanillaCream.ignoresSafeArea()

            VStack {
                PlantVine().frame(height: 390)
                Spacer()
            }

            VStack {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Kyari")
                            .font(.system(size: 35, weight: .light, design: .monospaced))
                            .tracking(2)
                            .foregroundStyle(Color.loginInk)
                            .padding(.bottom)
                        Text("Better plants.").foregroundStyle(.secondary)
                        Text("Better days.").foregroundStyle(.secondary)
                    }
                    .padding(.trailing)
                    .padding(.bottom)

                    Image("Pixel Plant Under Sunlit Sky")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 110, height: 270)
                        .clipShape(Capsule())
                        .offset(x: -10, y: 40)
                        .padding(.trailing)
                }
                Spacer()
            }

            LoginSheet(background: .white, onSignIn: onSignIn)
        }
    }
}

/// Dark design: same layout without the vine, and a black sign-in card.
struct LoginDark: View {
    var onSignIn: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.vanillaCream.ignoresSafeArea()

            VStack {
                Image("Pixel Plant Under Sunlit Sky")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 130, height: 300)
                    .clipShape(Capsule())
                    .offset(x: 65, y: 20)
                Spacer()
            }

            LoginSheet(background: .black, onSignIn: onSignIn)
        }
    }
}

/// White (light) or black (dark) bottom card with the three sign-in buttons.
struct LoginSheet: View {
    let background: Color
    var onSignIn: () -> Void

    var body: some View {
        // Only the top corners are rounded, so the card looks like it rises from the bottom edge.
        UnevenRoundedRectangle(topLeadingRadius: 48, topTrailingRadius: 48)
            .fill(background)
            .frame(height: 420)
            .ignoresSafeArea(edges: .bottom)
            .overlay {
                VStack(alignment: .center, spacing: 10) {
                    Text("Welcome").font(.largeTitle)

                    VStack(alignment: .center) {
                        Text("Sign in to start your")
                        Text("planting journey")
                    }
                    .foregroundStyle(.secondary)
                    .padding(.bottom)

                    Button(action: onSignIn) {
                        Label {
                            Text("Continue with Google")
                        } icon: {
                            Image("icons8-google-logo-48").resizable().scaledToFit().frame(width: 18, height: 18)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.secondary, lineWidth: 2))
                        .contentShape(RoundedRectangle(cornerRadius: 28))
                    }
                    .padding(.horizontal, 30)

                    Button(action: onSignIn) {
                        Label("Continue with Apple", systemImage: "apple.logo")
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(.black)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 28))
                            .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.secondary, lineWidth: 2))
                            .contentShape(RoundedRectangle(cornerRadius: 28))
                    }
                    .padding(.horizontal, 30)                }
            }
    }
}

/// The thin green vine with two leaves drawn across the top of the light design.
/// Points are fractions of the view's width and height, so it stretches with the screen.
struct PlantVine: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            // `addCurve` draws a smooth curve to the next point, bent towards the two control points.
            Path { path in
                path.move(to: CGPoint(x: -20, y: h * 0.55))
                path.addCurve(to: CGPoint(x: w * 0.26, y: h * 0.82),
                              control1: CGPoint(x: w * 0.11, y: h * 0.55), control2: CGPoint(x: w * 0.08, y: h * 0.82))
                path.addCurve(to: CGPoint(x: w * 0.69, y: h * 0.62),
                              control1: CGPoint(x: w * 0.43, y: h * 0.82), control2: CGPoint(x: w * 0.50, y: h * 0.61))
                path.addCurve(to: CGPoint(x: w * 1.05, y: h * 0.27),
                              control1: CGPoint(x: w * 0.92, y: h * 0.65), control2: CGPoint(x: w * 0.88, y: h * 0.28))
            }
            .stroke(Color(red: 0.59, green: 0.69, blue: 0.56), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

            LeafShape()
                .fill(Color(red: 0.62, green: 0.73, blue: 0.57))
                .frame(width: 18, height: 27)
                .rotationEffect(.degrees(15))
                .position(x: w * 0.15, y: h * 0.70)

            LeafShape()
                .fill(Color(red: 0.62, green: 0.73, blue: 0.57))
                .frame(width: 18, height: 27)
                .rotationEffect(.degrees(-65))
                .position(x: w * 0.90, y: h * 0.36)
        }
        .allowsHitTesting(false)   // decoration only, taps go through to what's underneath
    }
}

/// A pointed leaf made of two curves. A `Shape` can be filled with any colour and sized freely.
struct LeafShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addQuadCurve(to: CGPoint(x: rect.width, y: 0), control: CGPoint(x: 0, y: 0))
        path.addQuadCurve(to: CGPoint(x: 0, y: rect.height), control: CGPoint(x: rect.width, y: rect.height))
        return path
    }
}

#Preview { LoginView(onSignIn: {}) }
