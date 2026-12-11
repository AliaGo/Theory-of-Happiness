//
//  RamenSingleView.swift
//  TOH
//

import SwiftUI

struct RamenSingleView: View {
    var ramen: Ramen

    var body: some View {
        HomeRamenCard(
            name: ramen.name,
            location: ramen.city,
            rating: ramen.rating,
            reviewCount: ramen.review,
            photoURL: ramen.coverPhotoURL
        )
    }
}

// Shared by Japanese and Taiwanese ramen cards on the homepage.
struct HomeRamenCard: View {
    let name: String
    let location: String
    let rating: Double
    let reviewCount: String
    let photoURL: URL?

    private let cardWidth: CGFloat = 224
    private let photoHeight: CGFloat = 156

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AsyncImage(url: photoURL) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    Rectangle()
                        .fill(Color(uiColor: .secondarySystemBackground))
                        .overlay {
                            Image(systemName: "photo")
                                .font(.title2)
                                .foregroundStyle(.tertiary)
                        }
                }
            }
            .frame(width: cardWidth, height: photoHeight)
            .clipped()
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                Text(name)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2, reservesSpace: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Color.orange)
                        Text(rating, format: .number.precision(.fractionLength(2)))
                            .fontWeight(.semibold)
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                    }
                    .fixedSize()

                    HStack(spacing: 3) {
                        Image(systemName: "text.bubble")
                        Text(reviewCount)
                    }
                    .fixedSize()

                    Spacer(minLength: 0)

                    Text(location)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(location)，評分 \(rating.formatted(.number.precision(.fractionLength(2))))，\(reviewCount) 則評論")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .frame(width: cardWidth)
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)
    }
}

#Preview {
    RamenSingleView(ramen: Ramen(id: 1, name: "ラーメン人生JET", city: "大阪", station: "福島駅", address: "大阪府大阪市福島区福島7-12-2", isFeatured: false, isFavorite: false, year: [2023], rating: 3.77, review: "2919", open: "11:00", url: "https://tabelog.com/osaka/A2701/A270108/27050827/", imageURL: ["https://tblg.k-img.com/restaurant/images/Rvw/113618/150x150_square_113618100.jpg", "https://tblg.k-img.com/restaurant/images/Rvw/113618/150x150_square_113618102.jpg"], category: Ramen.Category.osaka, imageName: "ラーメン人生JET"))
}


