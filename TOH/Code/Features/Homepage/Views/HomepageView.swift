//
//  HomepageView.swift
//  TOH
//
//  Created by Alia on 2025/2/6.
//

import Foundation
import SwiftUI


struct HomepageView: View {
    
    @StateObject private var viewModel = HomepageViewModel()
    @ObservedObject private var premiumAccess = CastlePremiumAccess.shared
    @StateObject private var battleReportViewModel = BattleReportViewModel()
    @State private var showClanPicker = false
    @State private var showNicknamePrompt = false
    
    //@Environment(ModelData.self) var modelData //地端資料
    
    //This path can come from environmene object View Model
    @Binding var path: [HomeNavigation]
    
    var castlebuttonItems: [String] = ["北海道・東北", "関東・甲信越", "北陸・東海", "近畿", "中国・四国", "九州・沖縄"]
    @State var selectedIndex1 = 0
    
    @Namespace private var buttonItemTransition1
    var isActive: Bool = false
    @State var isHokkaido: Bool = true
    @State var isKantou: Bool = false
    @State var isNorth: Bool = false
    @State var isKansai: Bool = false
    @State var isCenter: Bool = false
    @State var isKyushu: Bool = false
    
    var HokkaidoCastle: [Castle] {
        viewModel.castles.filter {
            $0.id < 14
        }
    }
    var KantouCastle: [Castle] {
        viewModel.castles.filter {
            $0.id >= 14 && $0.id < 33
        }
    }
    var NorthCastle: [Castle] {
        viewModel.castles.filter {
            $0.id >= 33 && $0.id < 49
        }
    }
    var KansaiCastle: [Castle] {
        viewModel.castles.filter {
            $0.id >= 49 && $0.id < 63
        }
    }
    var CenterCastle: [Castle] {
        viewModel.castles.filter {
            $0.id >= 63 && $0.id < 85
        }
    }
    var KyushuCastle: [Castle] {
        viewModel.castles.filter {
            $0.id >= 85 && $0.id < 101
        }
    }
    
    // Homepage Ramen 100
    var ramenbuttonItems: [String] = ["Osaka", "Tokyo", "East", "West", "Hokkaido", "Kanagawa", "Aichi"]
    @State var selectedIndex2 = 0
    @Namespace private var buttonItemTransition
    //var isActive: Bool = false
    @State var isOsaka: Bool = true
    @State var isTokyo: Bool = false
    @State var isEast: Bool = false
    @State var isWest: Bool = false
    
    
    var EastRamen: [Ramen] {
        viewModel.ramens.filter {
            $0.belongs(to: .east)
        }
    }
    var WestRamen: [Ramen] {
        viewModel.ramens.filter {
            $0.belongs(to: .west)
        }
    }
    var TokyoRamen: [Ramen] {
        viewModel.ramens.filter {
            $0.belongs(to: .tokyo)
        }
    }
    var OsakaRamen: [Ramen] {
        viewModel.ramens.filter {
            $0.belongs(to: .osaka)
        }
    }
    
    var HokkaidoRamen: [Ramen] {
        viewModel.ramens.filter { $0.belongs(to: .hokkaido) }
    }

    var KanagawaRamen: [Ramen] {
        viewModel.ramens.filter { $0.belongs(to: .kanagawa) }
    }

    var AichiRamen: [Ramen] {
        viewModel.ramens.filter { $0.belongs(to: .aichi) }
    }

    // Homepage Taipei Ramen
    var twRamenbuttonItems: [String] = ["red", "orange", "green", "blue", "yellow", "brown", "airport" ]
    @State var selectedIndex3 = 0
    @Namespace private var buttonItemTransition2
    //var isActive: Bool = false
    @State var isRed: Bool = true
    @State var isOrange: Bool = false
    @State var isGreen: Bool = false
    @State var isBlue: Bool = false
    @State var isYellow: Bool = false
    @State var isBrown: Bool = false
    @State var isAirport: Bool = false
    
    
    var RedRamen: [TWRamen] {
        viewModel.twRamens.filter {
            $0.mrtLine.contains("red")
        }
    }
    var OrangeRamen: [TWRamen] {
        viewModel.twRamens.filter {
            $0.mrtLine.contains("orange")
        }
    }
    var GreenRamen: [TWRamen] {
        viewModel.twRamens.filter {
            $0.mrtLine.contains("green")
        }
    }
    var BlueRamen: [TWRamen] {
        viewModel.twRamens.filter {
            $0.mrtLine.contains("blue")
        }
    }
    var YellowRamen: [TWRamen] {
        viewModel.twRamens.filter {
            $0.mrtLine.contains("yellow")
        }
    }
    var BrownRamen: [TWRamen] {
        viewModel.twRamens.filter {
            $0.mrtLine.contains("brown")
        }
    }
    var AirportRamen: [TWRamen] {
        viewModel.twRamens.filter {
            $0.mrtLine.contains("airport")
        }
    }

    // MARK: - 共用的 navigationDestination 內容
    // 4 個地方都呼叫這個方法，之後要新增/修改畫面只要改這裡一處即可，
    // 不用擔心改了 A 忘記改 B、C、D。
    @ViewBuilder
    private func homeDestination(for screen: HomeNavigation) -> some View {
        switch screen {
            case .child: CastleView()
            case .secondChild: RamenListView(ramens: viewModel.ramens)
            case .thirdChild: TWRamenListView(ramens: viewModel.twRamens)
        }
    }
    
    var body: some View {
        
        NavigationStack(path: $path.animation(.easeOut)){
            VStack(spacing: 25) {
                VStack(spacing: 14) {
                    HStack(alignment: .bottom, spacing: 10) {
                        Spacer()
                        
                        
                        NavigationLink {
                            PointShopView()
                        }label: {
                            Image("point")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 25, height: 25, alignment: .leading)
                        }
                        
                        NavigationLink {
                            BattleReportCenterView(viewModel: battleReportViewModel)
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "bell")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(Color.myGreen2)
                                    .frame(width: 30, height: 30)

                                if battleReportViewModel.unreadCount > 0 {
                                    Text(battleReportViewModel.unreadCount > 9 ? "9+" : "\(battleReportViewModel.unreadCount)")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 4)
                                        .frame(minWidth: 16, minHeight: 16)
                                        .background(Color.red, in: Capsule())
                                        .offset(x: 6, y: -4)
                                }
                            }
                        }
                        .padding(.trailing, 4)

                    }
                    .padding(.horizontal, 20)
                    
                    HStack(spacing: 12) {
                        if let kamonName = viewModel.user?.kamonName,
                           !kamonName.isEmpty {
                            ZStack {
                                Image(kamonName)
                                    .resizable()
                                    .renderingMode(.template)
                                    .scaledToFit()
                                    .foregroundStyle(Color("MyGreen1"))
                                    .frame(width: 36, height: 36)
                                    .padding(8)
                                    .background(Color("MyGreen1").opacity(0.1), in: Circle())

                                if let frameAssetName = ShopCatalog.item(id: viewModel.user?.equippedKamonFrame)?.assetName {
                                    Image(frameAssetName)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 57, height: 57)
                                        .allowsHitTesting(false)
                                }
                            }
                            .frame(width: 58, height: 58)
                        }

                        VStack(alignment: .leading) {
                            Text("武將大人，今日也要再下一城嗎？")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 6) {
                                Text(viewModel.user?.userNickname ?? "未設定")
                                if let clan = viewModel.user?.samuraiClan, !clan.isEmpty {
                                    Text(clan)
                                        .font(.caption.bold())
                                        .foregroundStyle(Color("MyGreen1"))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color("MyGreen1").opacity(0.12), in: Capsule())
                                }
                            }
                                .font(.system(size: 24, weight: .bold))
                                .padding(.top, 1)

                            if let title = ShopCatalog.item(id: viewModel.user?.equippedTitle)?.name {
                                Label(title, systemImage: "medal.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.black.opacity(0.08), in: Capsule())
                            }
                            
                            Label("天下統一之路，仍在延續。", systemImage: "flag.checkered")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Color("MyGreen1"))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    HStack(spacing: 8) {
                        HomeProgressStatCard(
                            icon: "seal.fill",
                            title: "印章",
                            value: "\(viewModel.user?.stamps ?? 0)",
                            tint: Color("MyGreen1")
                        )
                        HomeProgressStatCard(
                            icon: "p.circle.fill",
                            title: "點數",
                            value: "\(viewModel.user?.points ?? 0)",
                            tint: .orange
                        )
                        HomeProgressStatCard(
                            icon: "crown.fill",
                            title: "攻城排名",
                            value: viewModel.castleRank.map { "#\($0)" } ?? "無排名",
                            tint: .yellow
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 2)

                    ScrollView(.vertical){
                        VStack{
                            HStack(alignment: .center, spacing: 15) {
                                Text("日本百名城")
                                    .fontWeight(.semibold)
                                    .font(.system(size: 25))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity ,alignment: .leading)
                                
                                Button(action: {
                                    path.append(.child)  //push 到 CastleListView
                                }) {
                                    HStack {
                                        Text("SEE ALL")
                                            .font(.system(size: 15))
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.myGreen2)

                                        Image("seeMore")
                                            .frame(alignment: .trailing)
                                            .padding(.trailing, 30)
                                    }
                                }
                                
                                //.navigationTitle("Home")
                                
                                
                            }.padding(.leading, 30)
                                .padding(.vertical, 5)
                            ScrollView(.horizontal, showsIndicators: false){
                                HStack{
                                    ForEach(castlebuttonItems.indices, id: \.self) { index in
                                        
                                        TabbarItem(name: castlebuttonItems[index], isActive: selectedIndex1 == index, namespace: buttonItemTransition1)
                                            .onTapGesture {
                                                withAnimation(.easeInOut) {
                                                    selectedIndex1 = index
                                                }
                                                if selectedIndex1 == 0 {
                                                    isHokkaido = true
                                                    isKantou = false
                                                    isNorth = false
                                                    isKansai = false
                                                    isCenter = false
                                                    isKyushu = false
                                                }
                                                if selectedIndex1 == 1 {
                                                    isHokkaido = false
                                                    isKantou = true
                                                    isNorth = false
                                                    isKansai = false
                                                    isCenter = false
                                                    isKyushu = false
                                                }
                                                if selectedIndex1 == 2 {
                                                    isHokkaido = false
                                                    isKantou = false
                                                    isNorth = true
                                                    isKansai = false
                                                    isCenter = false
                                                    isKyushu = false
                                                }
                                                if selectedIndex1 == 3 {
                                                    isHokkaido = false
                                                    isKantou = false
                                                    isNorth = false
                                                    isKansai = true
                                                    isCenter = false
                                                    isKyushu = false
                                                }
                                                if selectedIndex1 == 4 {
                                                    isHokkaido = false
                                                    isKantou = false
                                                    isNorth = false
                                                    isKansai = false
                                                    isCenter = true
                                                    isKyushu = false
                                                }
                                                if selectedIndex1 == 5 {
                                                    isHokkaido = false
                                                    isKantou = false
                                                    isNorth = false
                                                    isKansai = false
                                                    isCenter = false
                                                    isKyushu = true
                                                }
                                                
                                            }
                                        
                                    }
                                    
                                }.padding(.leading, 30)
                            }
                            .scrollIndicators(.hidden)
                            
                            ScrollView(.horizontal) {
                                if isHokkaido {
                                    CastleSwitchView(castleArray: HokkaidoCastle)
                                }
                                if isKantou {
                                    CastleSwitchView(castleArray: KantouCastle)
                                }
                                if isNorth {
                                    CastleSwitchView(castleArray: NorthCastle)
                                }
                                if isKansai {
                                    CastleSwitchView(castleArray: KansaiCastle)
                                }
                                if isCenter {
                                    CastleSwitchView(castleArray: CenterCastle)
                                }
                                if isKyushu {
                                    CastleSwitchView(castleArray: KyushuCastle)
                                }
                                
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .scrollIndicators(.hidden)
                            
                            
                        }
                        .navigationDestination(for: HomeNavigation.self) { screen in
                            homeDestination(for: screen)
                        }
                        .padding(.vertical, 10)
                        
                        
                        ContinuedCastlePremiumEntry(castles: viewModel.castles)
                            .padding(.vertical, 10)

                        CastleNewsHomeEntry()
                            .padding(.horizontal, 30)

                        VStack {
                            HStack(alignment: .center, spacing: 15) {
                                Text("日本拉麵百名店")
                                    .fontWeight(.semibold)
                                    .font(.system(size: 25))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity ,alignment: .leading)
                                
                                NavigationLink(value: HomeNavigation.secondChild) {
                                    Text("SEE ALL")
                                        .font(.system(size: 15))
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.myGreen2)
                                    
                                    Image("seeMore")
                                        .frame(alignment: .trailing)
                                        .padding(.trailing, 30)
                                    
                                    
                                }
                                
                                
                                
                                //.navigationTitle("Home")
                                 
                            }.padding(.leading, 30)
                            
                            ScrollView(.horizontal) {
                            HStack{
                                ForEach(ramenbuttonItems.indices, id: \.self) { index in

                                    TabbarItem(name: ramenbuttonItems[index], isActive: selectedIndex2 == index, namespace: buttonItemTransition)
                                        .onTapGesture {
                                            withAnimation(.easeInOut) {
                                                selectedIndex2 = index
                                            }
                                            isOsaka = selectedIndex2 == 0
                                            isTokyo = selectedIndex2 == 1
                                            isEast = selectedIndex2 == 2
                                            isWest = selectedIndex2 == 3
                                            
                                        }
                                        
                                }
                                
                            }.padding(.leading, 10)
                            }
                            .scrollIndicators(.hidden)
                            
                            
                            ScrollView(.horizontal) {
                                ListRamenOnHome(isWhere: isOsaka, list: OsakaRamen)
                                ListRamenOnHome(isWhere: isTokyo, list: TokyoRamen)
                                ListRamenOnHome(isWhere: isEast, list: EastRamen)
                                ListRamenOnHome(isWhere: isWest, list: WestRamen)
                                ListRamenOnHome(isWhere: selectedIndex2 == 4, list: HokkaidoRamen)
                                ListRamenOnHome(isWhere: selectedIndex2 == 5, list: KanagawaRamen)
                                ListRamenOnHome(isWhere: selectedIndex2 == 6, list: AichiRamen)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .scrollIndicators(.hidden)
                             
                             
                        }
                        .navigationDestination(for: HomeNavigation.self) { screen in
                            homeDestination(for: screen)
                        }
                        .padding(.vertical, 10)
                        
                        VStack {
                            HStack(alignment: .center, spacing: 15) {
                                Text("精選台北拉麵")
                                    .fontWeight(.semibold)
                                    .font(.system(size: 25))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity ,alignment: .leading)
                            
                                
                                NavigationLink(value: HomeNavigation.thirdChild) {
                                    Text("SEE ALL")
                                        .font(.system(size: 15))
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.myGreen2)
                                    
                                    Image("seeMore")
                                        .frame(alignment: .trailing)
                                        .padding(.trailing, 30)
                                    
                                    
                                }
                                
                                
                                
                                //.navigationTitle("Home")
                                 
                            }.padding(.leading, 30)
                            
                            ScrollView(.horizontal, showsIndicators: false){
                                HStack{
                                    ForEach(twRamenbuttonItems.indices, id: \.self) { index in

                                        TabbarItem(name: twRamenbuttonItems[index], isActive: selectedIndex3 == index, namespace: buttonItemTransition2)
                                            .onTapGesture {
                                                withAnimation(.easeInOut) {
                                                    selectedIndex3 = index
                                                }
                                                if selectedIndex3 == 0 {
                                                    isRed = true
                                                    isOrange = false
                                                    isGreen = false
                                                    isBlue = false
                                                    isYellow = false
                                                    isBrown = false
                                                    isAirport = false
                                                }
                                                if selectedIndex3 == 1 {
                                                    isRed = false
                                                    isOrange = true
                                                    isGreen = false
                                                    isBlue = false
                                                    isYellow = false
                                                    isBrown = false
                                                    isAirport = false
                                                }
                                                if selectedIndex3 == 2 {
                                                    isRed = false
                                                    isOrange = false
                                                    isGreen = true
                                                    isBlue = false
                                                    isYellow = false
                                                    isBrown = false
                                                    isAirport = false
                                                }
                                                if selectedIndex3 == 3 {
                                                    isRed = false
                                                    isOrange = false
                                                    isGreen = false
                                                    isBlue = true
                                                    isYellow = false
                                                    isBrown = false
                                                    isAirport = false
                                                }
                                                if selectedIndex3 == 4 {
                                                    isRed = false
                                                    isOrange = false
                                                    isGreen = false
                                                    isBlue = false
                                                    isYellow = true
                                                    isBrown = false
                                                    isAirport = false
                                                }
                                                if selectedIndex3 == 5 {
                                                    isRed = false
                                                    isOrange = false
                                                    isGreen = false
                                                    isBlue = false
                                                    isYellow = false
                                                    isBrown = true
                                                    isAirport = false
                                                }
                                                if selectedIndex3 == 6 {
                                                    isRed = false
                                                    isOrange = false
                                                    isGreen = false
                                                    isBlue = false
                                                    isYellow = false
                                                    isBrown = false
                                                    isAirport = true
                                                }
                                                
                                            }
                                            
                                    }
                                    
                                }
                            }.padding(.leading, 30)
                            .scrollIndicators(.hidden)
                            
                            
                            ScrollView(.horizontal) {
                                ListTWRamenOnHome(isWhere: isRed, list: RedRamen)
                                ListTWRamenOnHome(isWhere: isOrange, list: OrangeRamen)
                                ListTWRamenOnHome(isWhere: isGreen, list: GreenRamen)
                                ListTWRamenOnHome(isWhere: isBlue, list: BlueRamen)
                                ListTWRamenOnHome(isWhere: isYellow, list: YellowRamen)
                                ListTWRamenOnHome(isWhere: isBrown, list: BrownRamen)
                                ListTWRamenOnHome(isWhere: isAirport, list: AirportRamen)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .scrollIndicators(.hidden)
                             
                             
                        }
                        .navigationDestination(for: HomeNavigation.self) { screen in
                            homeDestination(for: screen)
                        }
                        .padding(.vertical, 10)
                        
                        
                        VStack {
                            Text("集章冊")
                                .fontWeight(.semibold)
                                .font(.system(size: 25))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity ,alignment: .leading)
                                .padding(.leading, 30)
                            
                            
                            ScrollView(.horizontal) {
                                let rows = [GridItem()]
                                LazyHGrid(rows: rows, spacing: 20){
                                    NavigationLink {
                                        CastleStampsView(area: "北海道・東北", mainColor: Color.gray)
                                    } label: {
                                        StampBookView(blockImg: "北海道東北", backgroundColor: .white, frontColor: .black, num: 13)
                                    }
                                    
                                    NavigationLink {
                                        CastleStampsView(area: "関東・甲信越", mainColor: Color.yellow)
                                    } label: {
                                        StampBookView(blockImg: "関東甲信越", backgroundColor: .white, frontColor: .black, num: 19)
                                    }
                                    
                                    NavigationLink {
                                        CastleStampsView(area: "北陸・東海", mainColor: Color.blue)
                                    } label: {
                                        StampBookView(blockImg: "北陸東海", backgroundColor: .white, frontColor: .black, num: 16)
                                    }
                                    
                                    NavigationLink {
                                        CastleStampsView(area: "近畿", mainColor: Color.myGreen2)
                                    } label: {
                                        StampBookView(blockImg: "近畿", backgroundColor: .white, frontColor: .black, num: 14)
                                    }
                                    
                                    NavigationLink {
                                        CastleStampsView(area: "中国・四国", mainColor: Color.purple)
                                    } label: {
                                        StampBookView(blockImg: "中国四国", backgroundColor: .white, frontColor: .black, num: 22)
                                    }
                                    
                                    NavigationLink {
                                        CastleStampsView(area: "九州・沖縄", mainColor: Color.brown)
                                    } label: {
                                        StampBookView(blockImg: "九州沖縄", backgroundColor: .white, frontColor: .black, num: 16)
                                    }
                                    
                                }.padding(.leading, 30)
                                
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .scrollIndicators(.hidden)
                            
                        }
                        
                        VStack {
                            Text("小知識專區")
                                .fontWeight(.semibold)
                                .font(.system(size: 25))
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity ,alignment: .leading)
                                .padding(.leading, 30)
                            
                            
                            ScrollView(.horizontal) {
                                let rows = [GridItem()]
                                LazyHGrid(rows: rows, spacing: 20){
                                    NavigationLink {
                                        
                                        CardView(type: "castleQA")
                                    } label: {
                                        BlockView(blockName: "日本城用語辭典", blockImg: "城堡辭典", backgroundColor: .white, frontColor: .white, eyebrow: "CASTLE GLOSSARY", symbolName: "character.book.closed.fill", detail: "從基本名詞開始認識")
                                    }
                                    
                                    NavigationLink {
                                        CardView(type: "castleKnowledge")
                                    } label: {
                                        BlockView(blockName: "日本城相關知識", blockImg: "城堡知識", backgroundColor: .white, frontColor: .white, eyebrow: "CASTLE LIBRARY", symbolName: "building.columns.fill", detail: "歷史、結構與文化脈絡")
                                    }
                                    
                                    NavigationLink {
                                        SamuraiIntroView()
                                    } label: {
                                        ZStack {
                                            BlockView(blockName: "戰國十大名將", blockImg: "samurai_intro", backgroundColor: Color("MyGreen1").opacity(0.12), frontColor: .white, eyebrow: "SENGOKU HEROES", symbolName: "person.3.fill", detail: "十位名將的生涯與勢力")
                                            if UIImage(named: "samurai_intro") == nil {
                                                Image(systemName: "flag.2.crossed.fill")
                                                    .font(.system(size: 38))
                                                    .foregroundStyle(.white.opacity(0.42))
                                                    .offset(y: -34)
                                            }
                                        }
                                    }

                                    NavigationLink {
                                        RamenIntroView()
                                    } label: {
                                        BlockView(blockName: "拉麵大全", blockImg: "拉麵知識", backgroundColor: .white, frontColor: .white, eyebrow: "RAMEN GUIDE", symbolName: "fork.knife", detail: "一碗拉麵的風味地圖")
                                    }
                                    
                                }.padding(.leading, 30)
                                
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .scrollIndicators(.hidden)
                            
                            
                        }
                        .navigationDestination(for: HomeNavigation.self) { screen in
                            homeDestination(for: screen)
                        }
                    }
                    .scrollIndicators(.hidden)
                    
                }
                
                
                
            }
            .padding(.top, 30)
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .bottom) //透過 frame 設定全螢幕背景顏色或圖片
            .background(Color.myBackground)
            
        }
        .navigationDestination(for: HomeNavigation.self) { screen in
            homeDestination(for: screen)
        }
        .task{
            do {
                try await viewModel.loadCurrentUser()
                showNicknamePrompt = viewModel.needsNickname
                if !showNicknamePrompt { showClanPicker = viewModel.needsClanSelection }
                await viewModel.loadCastleRank()
            } catch {
                print("Error loading user: \(error)")
            }
            do {
                try await viewModel.fetchData()
            } catch {
                print("Error fetching data: \(error)")
            }
        }
        .onChange(of: premiumAccess.isPremium) { _, _ in
            Task { viewModel.castles = (try? await CastleManager.shared.getAllCastles()) ?? viewModel.castles }
        }
        .task {
            await battleReportViewModel.startListening()
        }
        .sheet(isPresented: $showClanPicker) {
            ClanSelectionSheet { clan in
                try await viewModel.chooseSamuraiClan(clan)
                showClanPicker = false
            }
            .interactiveDismissDisabled()
        }
        .sheet(isPresented: $showNicknamePrompt, onDismiss: {
            if !viewModel.needsNickname && viewModel.needsClanSelection {
                showClanPicker = true
            }
        }) {
            MissingNicknameSheet { nickname in
                try await viewModel.saveNickname(nickname)
                showNicknamePrompt = false
            }
            .interactiveDismissDisabled()
        }
        .onAppear {
            Task {
                guard (try? AuthenticationManager.shared.getAuthenticatedUser()) != nil else { return }
                do {
                    try await viewModel.loadCurrentUser()
                    if viewModel.needsNickname && !showClanPicker { showNicknamePrompt = true }
                } catch {
                    print("Error loading user: \(error)")
                }
            }
        }
    }
}

private struct MissingNicknameSheet: View {
    let onSave: (String) async throws -> Void
    @State private var nickname = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "person.text.rectangle")
                    .font(.system(size: 42))
                    .foregroundStyle(Color.myGreen2)
                Text("請設定使用者名稱").font(.title2.bold())
                Text("你的名稱會顯示在個人頁與攻城榜上。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                TextField("輸入使用者名稱", text: $nickname)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                if let errorMessage {
                    Text(errorMessage).font(.caption).foregroundStyle(.red)
                }
                Button {
                    let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else {
                        errorMessage = "請輸入使用者名稱。"
                        return
                    }
                    isSaving = true
                    Task {
                        defer { isSaving = false }
                        do {
                            try await onSave(trimmed)
                        } catch {
                            errorMessage = "無法儲存並同步攻城榜，請確認網路或權限後重試。"
                        }
                    }
                } label: {
                    if isSaving { ProgressView() } else { Text("儲存名稱") }
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.myGreen2)
                .disabled(isSaving)
            }
            .padding(28)
            .frame(maxWidth: 440)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct BattleReportCenterView: View {
    @ObservedObject var viewModel: BattleReportViewModel

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()

            if viewModel.isLoading {
                ProgressView("正在整理戰報…")
            } else if viewModel.reports.isEmpty {
                emptyState
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 12) {
                        battleHeader

                        ForEach(viewModel.reports) { report in
                            BattleReportRow(report: report)
                        }
                    }
                    .padding(20)
                }
            }
        }
        .navigationTitle("戰報")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.unreadCount > 0 {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("全部已讀") {
                        Task { await viewModel.markAllAsRead() }
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
        .task {
            await viewModel.startListening()
        }
        .onAppear {
            Task { await viewModel.markAllAsRead() }
        }
    }

    private var battleHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: "scroll.fill")
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.black, in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text("天下戰報")
                    .font(.headline.weight(.bold))
                Text("最新 20 則動態，僅在 TOH 內顯示。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "scroll")
                .font(.system(size: 42, weight: .light))
            Text("暫無戰報")
                .font(.title3.weight(.bold))
            Text("有人按讚、留言，或你獲得新的城堡印章時，消息會記錄在這裡。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
        }
    }
}

private struct BattleReportRow: View {
    let report: BattleReport

    private var icon: String {
        switch report.type {
        case .like: "heart.fill"
        case .comment: "text.bubble.fill"
        case .stamp: "seal.fill"
        }
    }

    private var title: String {
        switch report.type {
        case .like: "你的旅途獲得一個讚"
        case .comment: "你的旅途收到新留言"
        case .stamp: "新的城堡印章入手！"
        }
    }

    private var message: String {
        switch report.type {
        case .like: "\(report.actorName) 為你的貼文喝采。"
        case .comment: "\(report.actorName) 在你的貼文留下了訊息。"
        case .stamp: "恭喜攻下 \(report.castleName ?? "這座城")，印章已收進集章冊。"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(report.type == .stamp ? .white : .black)
                .frame(width: 42, height: 42)
                .background(report.type == .stamp ? Color.black : Color.black.opacity(0.08), in: Circle())

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(report.createdAt.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 0)

            if !report.isRead {
                Circle()
                    .fill(Color.red)
                    .frame(width: 7, height: 7)
                    .padding(.top, 6)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(report.isRead ? Color(uiColor: .systemBackground) : Color.black.opacity(0.045), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(report.isRead ? Color.clear : Color.black.opacity(0.08), lineWidth: 1)
        }
    }
}

struct ClanSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedClan: SamuraiClan
    @State private var isSaving = false
    @State private var errorMessage: String?

    let currentClanName: String?
    let isChangingClan: Bool
    let onConfirm: (SamuraiClan) async throws -> Void

    init(
        currentClanName: String? = nil,
        isChangingClan: Bool = false,
        onConfirm: @escaping (SamuraiClan) async throws -> Void
    ) {
        self.currentClanName = currentClanName
        self.isChangingClan = isChangingClan
        self.onConfirm = onConfirm
        _selectedClan = State(initialValue: SamuraiClan.all.first { $0.name == currentClanName } ?? SamuraiClan.all[0])
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Image(systemName: "seal.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(.black)
                    .padding(.top, 18)

                Text(isChangingClan ? "選擇新的武士家族" : "武士大人，請選擇您的主君")
                    .font(.title3.bold())
                Text(isChangingClan ? "按下儲存後會播放一則廣告，關閉廣告後更新家族與家紋。" : "歸屬武將後，即可領取專屬家紋，名列攻城榜。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(SamuraiClan.all) { clan in
                        Button {
                            selectedClan = clan
                            errorMessage = nil
                        } label: {
                            HStack(spacing: 9) {
                                Image(clan.kamonName)
                                    .resizable()
                                    .renderingMode(.template)
                                    .scaledToFit()
                                    .foregroundStyle(.black)
                                    .frame(width: 30, height: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(clan.name).font(.subheadline.bold())
                                    Text(clan.motto).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .background(Color.black.opacity(selectedClan == clan ? 0.08 : 0.025), in: RoundedRectangle(cornerRadius: 13))
                            .overlay(RoundedRectangle(cornerRadius: 13).stroke(selectedClan == clan ? Color.black : .clear, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .disabled(isSaving)

                Button {
                    guard !isSaving else { return }
                    isSaving = true
                    errorMessage = nil
                    Task {
                        do {
                            try await onConfirm(selectedClan)
                        } catch {
                            errorMessage = (error as? RewardedAdFlowError)?.message ?? error.localizedDescription
                        }
                        isSaving = false
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(selectedClan.kamonName)
                            .resizable()
                            .renderingMode(.template)
                            .scaledToFit()
                            .foregroundStyle(.black)
                            .frame(width: 25, height: 25)
                        Text(isChangingClan ? "儲存家族並播放廣告" : "加入 \(selectedClan.name)，領取家紋")
                            .font(.headline)
                        if isSaving { ProgressView().tint(.black) }
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 15))
                    .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.black, lineWidth: 1.5))
                }
                .disabled(isSaving || (isChangingClan && selectedClan.name == currentClanName))
                .padding(.horizontal, 20)
                .padding(.top, 4)

                if isChangingClan { RewardedAdPrivacyButton() }

                if let errorMessage {
                    Text(errorMessage).font(.caption).foregroundStyle(.red)
                }
            }
            .padding(.bottom, 28)
        }
        .navigationTitle(isChangingClan ? "重新選擇家族" : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isChangingClan {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .disabled(isSaving)
                }
            }
        }
        .interactiveDismissDisabled(isSaving || !isChangingClan)
        .presentationDetents([.large])
        .presentationCornerRadius(28)
    }
}

#Preview("ContentView") {
    HomepageView(path: .constant([HomeNavigation]()))//.environment(ModelData())
}

// 轉場tabbar定義
struct TabbarItem: View {
    var name: String
    var isActive: Bool = false
    let namespace: Namespace.ID

    var body: some View {
        if isActive {
            Text(name)
                .font(.subheadline)
                .padding(.horizontal)
                .padding(.vertical, 4)
                .foregroundColor(.white)
                .background(Capsule().foregroundColor(.myGreen2))
                .matchedGeometryEffect(id: "highlightmenuitem", in: namespace)
        } else {
            Text(name)
                .font(.subheadline)
                .padding(.horizontal)
                .padding(.vertical, 4)
                .foregroundColor(.black)
                .background(Capsule().foregroundColor(.white))
        }

    }
}

private struct HomeProgressStatCard: View {
    let icon: String
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: icon)
                .font(.caption.bold())
                .foregroundStyle(tint)

            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 66)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(tint.opacity(0.16), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.06), radius: 5, y: 2)
    }
}

struct CastleSwitchView: View {
    let castleArray: [Castle]
    let rows = [GridItem()]
    
    var body: some View{
        LazyHGrid(rows: rows, spacing: 20) {
            ForEach(castleArray, id: \.self) { c in
                NavigationLink{
                    CastleInfoView(castle: c)
                        
                }label: {
                    VStack(spacing: 3){
                        AsyncImage(url: c.imageURL.first.flatMap(URL.init(string:))) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Color.black
                        }
                        .frame(width: 80, height: 80)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        
                        Text(c.name)
                            .font(.system(size: 12))
                            .fontWeight(.semibold)
                            .foregroundStyle(.black)
                        
                        
                        HStack(spacing: 3) {
                            Image("扇子左")
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: 10, maxHeight: 10, alignment: .leading)
                                
                            
                            Text(c.city)
                                .foregroundStyle(.myGreen2)
                                .font(.system(size: 10))
                            
                            Image("扇子右")
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: 10, maxHeight: 10, alignment: .leading)
                        }
                            
                    }.padding(.bottom, 3)
                }
                
                
            }
        }.padding(.leading, 30)
    }
    
}

private struct ContinuedCastlePremiumEntry: View {
    let castles: [Castle]
    @ObservedObject private var premiumAccess = CastlePremiumAccess.shared
    @State private var showPremium = false
    @State private var selectedArea = "北海道・東北"
    @Namespace private var areaTransition
    private let areas = ["北海道・東北", "関東・甲信越", "北陸・東海", "近畿", "中国・四国", "九州・沖縄"]

    private var continuedInArea: [Castle] {
        castles.filter { $0.effectiveSeries == .continued && $0.area == selectedArea }
            .sorted { $0.id < $1.id }
    }

    private var previewCastles: [Castle] {
        guard let url = Bundle.main.url(forResource: "castleCon100", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let castles = try? JSONDecoder().decode([Castle].self, from: data) else { return [] }
        return Array(castles.filter { $0.area == selectedArea }.sorted { $0.id < $1.id }.prefix(10))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("續日本百名城")
                    .font(.system(size: 25, weight: .semibold))
                Spacer()
                if premiumAccess.isPremium {
                    NavigationLink {
                        CastleView(initialFilter: .continued)
                    } label: {
                        HStack {
                            Text("SEE ALL")
                                .font(.system(size: 15))
                                .fontWeight(.semibold)
                                .foregroundStyle(.myGreen2)
                            Image("seeMore")
                                .frame(alignment: .trailing)
                        }
                    }
                } else {
                    Text("PREMIUM").font(.caption.bold()).foregroundStyle(.myGreen2)
                }
            }
            .padding(.horizontal, 30)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(areas, id: \.self) { area in
                        Button {
                            withAnimation(.easeInOut) { selectedArea = area }
                        } label: {
                            TabbarItem(name: area, isActive: selectedArea == area, namespace: areaTransition)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.leading, 30)
            }

            if premiumAccess.isPremium {
                if continuedInArea.isEmpty {
                    Text("目前沒有此地區的續百名城")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .padding(.horizontal, 30)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        CastleSwitchView(castleArray: continuedInArea)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            } else {
            Button {
                showPremium = true
            } label: {
                GeometryReader { geometry in
                ZStack {
                    HStack(alignment: .top, spacing: 20) {
                        ForEach(previewCastles) { castle in
                            VStack(spacing: 4) {
                                AsyncImage(url: castle.imageURL.first.flatMap(URL.init(string:))) { image in
                                    image.resizable().scaledToFill()
                                } placeholder: {
                                    Color.gray.opacity(0.3)
                                }
                                .frame(width: 80, height: 80)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                Text(castle.name).font(.system(size: 12, weight: .semibold))
                                    .lineLimit(1)
                                Text(castle.city).font(.system(size: 10))
                            }
                            .frame(width: 80)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.leading, 30)
                    .blur(radius: 5)
                    .clipped()
                    Label("探索續百名城", systemImage: "lock.fill")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.regularMaterial, in: Capsule())
                }
                .frame(width: geometry.size.width, height: 125)
                .clipped()
                .contentShape(Rectangle())
                }
                .frame(height: 125)
            }
            .buttonStyle(.plain)
            }
        }
        .task { await premiumAccess.refresh() }
        .fullScreenCover(isPresented: $showPremium) {
            ContinuedCastlePremiumView()
        }
    }
}

struct ContinuedCastlePremiumView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var premiumAccess = CastlePremiumAccess.shared
    private let ink = Color(red: 0.14, green: 0.18, blue: 0.16)
    private let gold = Color(red: 0.67, green: 0.48, blue: 0.23)
    private let paper = Color(red: 0.97, green: 0.96, blue: 0.93)

    private var purchaseTitle: String {
        if premiumAccess.isPremium { return "已解鎖 Premium" }
        if !CastlePremiumAccess.purchasesEnabled { return "Premium 準備開放" }
        if premiumAccess.isProcessing { return "正在處理…" }
        if premiumAccess.isLoadingProduct { return "正在載入商品…" }
        if let product = premiumAccess.product { return "以 \(product.displayPrice) 買斷 Premium" }
        return "重新載入商品"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    hero

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("PREMIUM 特典")
                                .font(.caption.weight(.bold))
                                .tracking(2)
                                .foregroundStyle(gold)
                            Spacer()
                            Text("一次購買，非訂閱")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        VStack(spacing: 0) {
                            benefit("續百名城完整內容", detail: "探索更多城郭與巡禮資訊", status: nil)
                            Divider().padding(.leading, 32)
                            benefit("百名城雙週報", detail: "掌握城郭情報與巡禮消息", status: nil)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 3)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16))

                        VStack(alignment: .leading, spacing: 4) {
                            Label("未來規劃", systemImage: "sparkles")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(ink)
                            Text("日本遊記、限時任務、季節活動、每日精選城堡")
                                .font(.caption)
                                .foregroundStyle(ink.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)
                            Text("功能與開放時間尚未確定。")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))

                        Button {
                            Task { await premiumAccess.purchase() }
                        } label: {
                            Text(purchaseTitle)
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundStyle(.white)
                                .background(ink.opacity(premiumAccess.isPremium ? 0.5 : 1), in: RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(premiumAccess.isPremium || !CastlePremiumAccess.purchasesEnabled || premiumAccess.isLoadingProduct || premiumAccess.isProcessing)

                        Button("恢復購買") { Task { await premiumAccess.restore() } }
                            .font(.subheadline)
                            .foregroundStyle(ink)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .disabled(premiumAccess.isProcessing)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 18)
                }
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
            .background(paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(ink)
                    }
                    .accessibilityLabel("關閉")
                }
            }
            .task {
                await premiumAccess.refresh()
                await premiumAccess.loadProduct()
            }
            .alert("Premium", isPresented: Binding(
                get: { premiumAccess.message != nil },
                set: { if !$0 { premiumAccess.message = nil } }
            )) {
                Button("確定", role: .cancel) { premiumAccess.message = nil }
            } message: {
                Text(premiumAccess.message ?? "")
            }
        }
    }

    private var hero: some View {
        HStack(spacing: 17) {
            Image("Samurai")
                .resizable()
                .scaledToFit()
                .frame(width: 58, height: 58)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text("TOH PREMIUM")
                    .font(.caption.bold())
                    .tracking(2)
                    .foregroundStyle(gold)
                Text("開啟你的進階遠征")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text("以武士之心，探索日本城郭。")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.vertical, 19)
        .background(ink)
    }

    private func benefit(_ title: String, detail: String, status: String?) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(gold)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(title).font(.subheadline.bold()).foregroundStyle(ink)
                    Spacer(minLength: 4)
                    if let status { Text(status).font(.caption2.bold()).foregroundStyle(.secondary) }
                }
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 9)
    }
}

struct RamenListView: View {
    @StateObject private var viewModel = RamenViewModel()
    let ramens: [Ramen]
    @State private var searchText = ""
    @EnvironmentObject var userSession: UserSession
    @State private var showSignIn = false
    
    var filteredRamens: [Ramen] {
        if searchText.isEmpty {
            return ramens
        } else {
            return ramens.filter { $0.name.localizedStandardContains(searchText) ||
                $0.city.localizedStandardContains(searchText) ||
                $0.station.localizedStandardContains(searchText)
            }
        }
    }
    
    var features: [Ramen] {
        ramens.filter { $0.isFeatured }
    }
    
    var categories: [String: [Ramen]] {
        var grouped: [String: [Ramen]] = [:]
        for ramen in filteredRamens {
            for category in ramen.effectiveCategories {
                grouped[category.rawValue, default: []].append(ramen)
            }
        }
        return grouped
    }
    
    var body: some View {
            List{
                if features.count != 0{
                    PageView(pages: features.map { FeatureCard(ramen: $0) })
                        .listRowInsets(EdgeInsets())
                }
                
                ForEach(categories.keys.sorted(), id: \.self) { key in
                    CategoryRow(categoryName: key, items: categories[key]!){
                        showSignIn = true // 按下Fav按鈕需要登入時顯示登入畫面
                    }
                }
                .listRowInsets(EdgeInsets())
                
                
            }
            .listStyle(.inset)
            .navigationTitle("Ramen 100")
            .searchable(text: $searchText, prompt: "Search for a ramen")
#if DEBUG
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if (try? AuthenticationManager.shared.getAuthenticatedUser().uid) == "AX6fTlZT1OayI72HzkGfmcpeCR53" {
                        NavigationLink {
                            DeveloperRamenImportView()
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                        .accessibilityLabel("拉麵資料匯入工具")
                    }
                }
            }
#endif
            .fullScreenCover(isPresented: $showSignIn) {
                NavigationStack {
                    AuthenticationView(allowGuest: false)
                        .environmentObject(userSession)
                }
            }
        
        
        /*
         .task{
         try? await viewModel.getAllRamens()
         }
         */
         
    }
}
