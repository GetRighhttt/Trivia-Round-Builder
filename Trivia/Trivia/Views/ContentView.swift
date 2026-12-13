//
//  ContentView.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    CartoonTitleCard()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Cartoon Trivia")
                            .font(.system(.largeTitle, design: .rounded).weight(.black))
                            .accessibilityAddTraits(.isHeader)

                        Text("30 questions · Medium difficulty")
                            .font(.body)
                            .foregroundStyle(TriviaPalette.mutedInk)
                    }
                }
                .foregroundStyle(TriviaPalette.ink)
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                NavigationLink {
                    TriviaView()
                } label: {
                    UniversalButton(text: "Start round")
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 472)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(TriviaPalette.canvas)
            }
            .background(TriviaPalette.canvas.ignoresSafeArea())
        }
        .tint(TriviaPalette.ink)
    }
}

private struct CartoonTitleCard: View {
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 320, size.height / 230)
            var drawing = context
            drawing.translateBy(
                x: (size.width - 320 * scale) / 2,
                y: (size.height - 230 * scale) / 2
            )
            drawing.scaleBy(x: scale, y: scale)

            let antenna = Path { path in
                path.move(to: CGPoint(x: 134, y: 30))
                path.addLine(to: CGPoint(x: 158, y: 53))
                path.addLine(to: CGPoint(x: 183, y: 24))
            }
            drawing.stroke(antenna, with: .color(TriviaPalette.ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))

            let shadow = Path(roundedRect: CGRect(x: 82, y: 67, width: 173, height: 125), cornerRadius: 25)
            let television = Path(roundedRect: CGRect(x: 74, y: 59, width: 173, height: 125), cornerRadius: 25)
            let screen = Path(roundedRect: CGRect(x: 90, y: 75, width: 121, height: 93), cornerRadius: 19)

            drawing.fill(shadow, with: .color(TriviaPalette.ink))
            drawing.fill(television, with: .color(TriviaPalette.coral))
            drawing.stroke(television, with: .color(TriviaPalette.ink), lineWidth: 4)
            drawing.fill(screen, with: .color(TriviaPalette.canvas))
            drawing.stroke(screen, with: .color(TriviaPalette.ink), lineWidth: 3)

            for x in [125.0, 162.0] {
                let eye = Path(ellipseIn: CGRect(x: x, y: 105, width: 13, height: 17))
                drawing.fill(eye, with: .color(TriviaPalette.ink))
            }

            let smile = Path { path in
                path.move(to: CGPoint(x: 138, y: 132))
                path.addQuadCurve(to: CGPoint(x: 163, y: 132), control: CGPoint(x: 151, y: 148))
            }
            drawing.stroke(smile, with: .color(TriviaPalette.ink), style: StrokeStyle(lineWidth: 3, lineCap: .round))

            for y in [106.0, 129.0] {
                let dial = Path(ellipseIn: CGRect(x: 222, y: y, width: 12, height: 12))
                drawing.fill(dial, with: .color(TriviaPalette.card))
                drawing.stroke(dial, with: .color(TriviaPalette.ink), lineWidth: 2)
            }

            drawing.draw(
                Text(Image(systemName: "sparkle")).foregroundColor(TriviaPalette.coral).font(.system(size: 35)),
                at: CGPoint(x: 44, y: 62)
            )
            drawing.draw(
                Text(Image(systemName: "sparkle")).foregroundColor(TriviaPalette.green).font(.system(size: 28)),
                at: CGPoint(x: 276, y: 150)
            )
            drawing.draw(
                Text(Image(systemName: "sparkle")).foregroundColor(TriviaPalette.orange).font(.system(size: 17)),
                at: CGPoint(x: 51, y: 171)
            )
        }
        .aspectRatio(320 / 230.0, contentMode: .fit)
        .background(TriviaPalette.card, in: RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(TriviaPalette.ink, lineWidth: 2)
        }
        .accessibilityHidden(true)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
