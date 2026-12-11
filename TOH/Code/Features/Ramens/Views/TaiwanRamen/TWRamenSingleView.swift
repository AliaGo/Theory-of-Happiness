//
//  TWRamenSingleView.swift
//  TOH
//

import SwiftUI

struct TWRamenSingleView: View {
    var ramen: TWRamen

    private var coverPhotoURL: URL? {
        let photos = ramen.reviewImageUrls ?? []
        // Keep the existing second-photo choice when present, with safe fallbacks.
        let preferredPhoto = photos.count > 1 ? photos[1] : photos.first
        return [preferredPhoto, ramen.photo, ramen.streetView]
            .compactMap { $0 }
            .compactMap { URL(string: $0) }
            .first { $0.scheme == "https" || $0.scheme == "http" }
    }

    var body: some View {
        HomeRamenCard(
            name: ramen.name,
            location: ramen.city,
            rating: ramen.rating,
            reviewCount: String(ramen.reviews),
            photoURL: coverPhotoURL
        )
    }
}
