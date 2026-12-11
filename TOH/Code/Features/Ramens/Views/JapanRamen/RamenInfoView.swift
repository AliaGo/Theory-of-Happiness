//
//  RamenInfoView.swift
//  TOH
//
//  Created by Alia on 2025/2/19.
//

import Foundation

import SwiftUI
import MapKit

struct RamenInfoView: View {
    var ramen: Ramen

    var body: some View {
        //@Bindable var modelData = modelData
        
        
        ScrollView {
            /*
            MapView(coordinate: ramen.locationCoordinate, markerName: ramen.name)
            .frame(height: 300)
             */
            
            AsyncImage(url: ramen.coverPhotoURL) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .overlay {
                            Image(systemName: "photo")
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .frame(height: 250)
            .clipped()
                
            
            VStack(alignment: .leading) {
                HStack {
                    Text(ramen.name)
                        .font(.title)
                    //FavoriteButton(isSet: viewModel.ramens[ramenIndex].isFavorite)
                }
                HStack {
                    
                    AverageStarsView(rating: .constant(ramen.rating))
                    
                    Text(String(ramen.rating))
                    Image("ellipsis.message.fill")
                    Text(ramen.review)
                }
                HStack {
                    Text(ramen.address)
                        .font(.subheadline)
                    Spacer()
                    Text(ramen.city)
                        .font(.subheadline)
                }
                
                HStack {
                    Image(systemName: "tram.circle.fill")
                    
                    Text(ramen.station)
                        .font(.subheadline)
                        .padding(.trailing, 5)
                    
                }
                
                VStack(alignment: .leading){
                    Text("獲選百名店經歷：")
                        .font(.subheadline)
                    
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(50), spacing: 8), count: 5),
                        alignment: .leading,
                        spacing: 8
                    ) {
                        ForEach(ramen.year, id: \.self) { year in
                            Circle()
                                .frame(width: 50, height: 50)
                                .overlay(
                                    Text("百名店"+"\n"+String(year))
                                        .foregroundStyle(.white)
                                        .font(.system(.footnote, design: .rounded))
                                        .fontWeight(.heavy)
                                        .multilineTextAlignment(.center)
                                )

                        }
                    }
                }.padding(.top,5)
                
            
                RamenVisitInformation(ramen: ramen)

                if let url = URL(string: ramen.url) {
                    Link("查看食べログ店家頁面", destination: url)
                        .font(.subheadline.weight(.semibold))
                }
                /*
                HStack {
                    ForEach(ramen.tag, id:\.self){ tag in
                        Rectangle()
                            .overlay(
                                Text(tag)
                                    .foregroundStyle(.white)
                                    .font(.system(.footnote, design: .rounded))
                                    .fontWeight(.heavy)
                                    
                            )
                            .foregroundStyle(.myGreen2)
                            .frame(maxWidth:50, minHeight: 25,alignment: .leading)
                            .cornerRadius(45)
                        
                        
                    }
                    
                }
                */
                Divider()
                
                /*
                let columns = [GridItem(), GridItem(), GridItem()]
                
                ScrollView(.vertical, showsIndicators: false){
                    LazyVGrid(columns: columns) {
                            ForEach(ramen.imageURL, id:\.self){ url in
                                AsyncImage(url: URL(string: url)) { image in
                                    image.resizable()
                                } placeholder: {
                                    Color.black
                                }
                                .frame(width: 120, height: 100)
                                
                            }
                    }
                    
                }*/
                
                
                
            }.padding()
            
            ImageGalleryView(urls: ramen.imageURL)
                .padding()
                .edgesIgnoringSafeArea(.all)
        }
        .navigationTitle(ramen.name)
        .navigationBarTitleDisplayMode(.inline)
        
    }
}

// Presentation only: saved schedules do not represent a live opening status.
struct RamenVisitInformation: View {
    let ramen: Ramen

    private var hours: String? {
        if let text = ramenDetailText(ramen.businessHours?.text) { return text }
        let services = (ramen.businessHours?.services ?? []).compactMap { service -> String? in
            let parts = [ramenDetailText(service.days), ramenDetailText(service.time),
                         ramenDetailText(service.lastOrder).map { "最後點餐：\($0)" }].compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: "\n")
        }
        let notices = (ramen.businessHours?.notices ?? []).compactMap { ramenDetailText($0) }
        if !services.isEmpty {
            return (services + notices).joined(separator: "\n\n")
        }
        return ramenDetailText(([ramenDetailText(ramen.open)].compactMap { $0 } + notices).joined(separator: "\n\n"))
    }

    private var seats: String? {
        ramen.seats.map { "\($0) 席" } ?? ramenDetailText(ramen.seatsText)
    }

    var body: some View {
        RamenDetailSection(title: "營業與座位", icon: "clock") {
            if let hours {
                RamenDetailTextRow(title: "營業日與時間", value: hours)
            } else {
                Text("尚無營業時間資料，請查看店家網站。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let closed = ramenDetailText(ramen.closedDays) {
                Divider()
                RamenDetailTextRow(title: "定休日", value: closed)
            }
            if let seats {
                Divider()
                RamenDetailTextRow(title: "座位數", value: seats)
            }
        }
        .padding(.vertical, 12)
    }
}

struct RamenDetailSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct RamenDetailTextRow: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }
}

func ramenDetailText(_ raw: String?) -> String? {
    guard let raw else { return nil }
    let cleaned = raw.components(separatedBy: .newlines)
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    guard !["", "-", "—", "N/A", "null"].contains(cleaned) else { return nil }
    return cleaned
}

struct AverageStarsView: View {
    @Binding var rating: Double
    
    var body: some View {
        let starNum = rating / 1
        let num = Int(starNum)
        let range = 0..<num
        
        Group {
            ForEach(range, id: \.self) {_ in
                StarView(fillValue: 1)
            }
            StarView(fillValue: rating.truncatingRemainder(dividingBy: 1.0))
        }
        .frame(maxHeight: 16)
    }
}

struct StarView: View {
    var fillValue: Double
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle()
                Rectangle()
                    .fill(Color.orange)
                    .frame(width: geometry.size.width * fillValue)
            }
        }
        .mask(
            Image(systemName: "star.fill")
                .resizable()
        )
        .aspectRatio(1, contentMode: .fit)
    }
}

#Preview {
    RamenInfoView(ramen: Ramen(id: 1, name: "ラーメン人生JET", city: "大阪", station: "福島駅", address: "大阪府大阪市福島区福島7-12-2", isFeatured: false, isFavorite: false, year: [2023], rating: 3.77, review: "2919", open: "11:00", url: "https://tabelog.com/osaka/A2701/A270108/27050827/", imageURL: ["https://tblg.k-img.com/restaurant/images/Rvw/113618/150x150_square_113618100.jpg", "https://tblg.k-img.com/restaurant/images/Rvw/113618/150x150_square_113618102.jpg","https://tblg.k-img.com/restaurant/images/Rvw/113618/150x150_square_113618103.jpg","https://tblg.k-img.com/restaurant/images/Rvw/113618/150x150_square_113618106.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689386.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689387.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689388.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689389.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689390.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689406.jpg","https://tblg.k-img.com/restaurant/images/Rvw/272655/150x150_square_d98d71475cb0a55fffe27e37cdeec163.jpg","https://tblg.k-img.com/restaurant/images/Rvw/272655/150x150_square_93728773cc8cdf502fdfb6bab4f00058.jpg","https://tblg.k-img.com/restaurant/images/Rvw/272655/150x150_square_4fa49f242964af836929ab7c0a6eac6a.jpg","https://tblg.k-img.com/restaurant/images/Rvw/272655/150x150_square_61db505146c37f50be6d3a1fec2f7c63.jpg","https://tblg.k-img.com/restaurant/images/Rvw/271186/150x150_square_dcf8abcc0652f9cccf76b1871c3c1046.jpg","https://tblg.k-img.com/restaurant/images/Rvw/271186/150x150_square_f014e13dee3501cf97f221149217af1c.jpg","https://tblg.k-img.com/restaurant/images/Rvw/270992/150x150_square_9e5bb17e9dddb1c0be3e433d482eb829.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689364.jpg","https://tblg.k-img.com/restaurant/images/Rvw/4689/150x150_square_4689366.jpg","https://tblg.k-img.com/restaurant/images/Rvw/272655/150x150_square_ffe15ca4f94523c5a7a2e1af2cd34754.jpg"], category: Ramen.Category.osaka, imageName: "ラーメン人生JET"))
}

