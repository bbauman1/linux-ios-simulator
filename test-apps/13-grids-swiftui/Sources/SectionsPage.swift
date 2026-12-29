import SwiftUI

/// Cards that scroll sideways and snap, then two grids with different columns.
/// Headers stay at the top while their section scrolls. Every fourth grid tile has a badge.
struct SectionsPage: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 12) {
                            ForEach(0..<6, id: \.self) { Tile(number: $0, id: "card").frame(width: 280, height: 140) }
                        }
                        .scrollTargetLayout()
                    }
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .scrollTargetBehavior(.viewAligned)
                    .frame(height: 140)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                } header: {
                    SectionHeader(title: "Cards", index: 0)
                }
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                        ForEach(0..<15, id: \.self) { number in
                            Tile(number: number, id: "tile")
                                .frame(height: 100)
                                .overlay(alignment: .topTrailing) {
                                    if number.isMultiple(of: 4) { Badge().offset(x: 6, y: -6) }
                                }
                        }
                    }
                    .sectionPadding()
                } header: {
                    SectionHeader(title: "Three Columns", index: 1)
                }
                Section {
                    LazyVStack(spacing: 12) {
                        ForEach(0..<5, id: \.self) { MixedRow(first: $0 * 3) }
                    }
                    .sectionPadding()
                } header: {
                    SectionHeader(title: "Mixed Sizes", index: 2)
                }
            }
        }
        .accessibilityIdentifier("sections")
        .navigationTitle("Sections")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One large tile beside two stacked small ones.
struct MixedRow: View {
    let first: Int

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 12) {
                Tile(number: first, id: "mixed").frame(width: proxy.size.width * 0.6 - 12)
                VStack(spacing: 12) {
                    Tile(number: first + 1, id: "mixed")
                    Tile(number: first + 2, id: "mixed")
                }
            }
        }
        .frame(height: 200)
    }
}

struct SectionHeader: View {
    let title: String
    let index: Int

    var body: some View {
        Text(title)
            .font(.system(size: 20, weight: .bold))
            .accessibilityIdentifier("header-\(index)")
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 16)
            .background(Color(.systemBackground))
    }
}

struct Badge: View {
    var body: some View {
        Text("!")
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(.red, in: .circle)
    }
}

extension View {
    func sectionPadding() -> some View {
        padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
    }
}
