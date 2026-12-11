//
//  PointShopView.swift
//  TOH
//

import SwiftUI

struct PointShopView: View {
    @StateObject private var viewModel = PointShopViewModel()

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    shopHeader
                    DailyRewardAdCard { await viewModel.loadShop() }
                    categoryPicker

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(viewModel.filteredItems) { item in
                            ShopProductCard(
                                item: item,
                                isOwned: viewModel.ownedItemIDs.contains(item.id),
                                canAfford: viewModel.userPoints >= item.cost,
                                isPurchasing: viewModel.isPurchasing
                            ) {
                                Task { await viewModel.purchase(item) }
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 18)
            }
        }
        .navigationTitle("武士裝備庫")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    MyEquipmentView(viewModel: viewModel)
                } label: {
                    Image(systemName: "shield.lefthalf.filled")
                }
                .accessibilityLabel("我的裝備")
            }
        }
        .task {
            await viewModel.loadShop()
        }
        .alert(viewModel.alertTitle, isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    private var shopHeader: some View {
        HStack(spacing: 15) {
            ZStack {
                Circle()
                    .fill(.black)
                    .frame(width: 58, height: 58)
                Image(systemName: "seal.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("武士裝備庫")
                    .font(.title3.weight(.bold))
                Text("以探索獲得的點數，兌換專屬戰利品。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            VStack(alignment: .trailing, spacing: 2) {
                Text("持有點數")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                HStack(spacing: 3) {
                    Image(systemName: "p.circle.fill")
                    Text("\(viewModel.userPoints)")
                }
                .font(.headline.weight(.bold))
                .foregroundStyle(.black)
            }
        }
        .padding(16)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.black.opacity(0.08), lineWidth: 1)
        }
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(ShopItemType.allCases) { type in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            viewModel.selectedType = type
                        }
                    } label: {
                        Label(type.displayName, systemImage: type.iconName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(viewModel.selectedType == type ? .white : .primary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 10)
                            .background(viewModel.selectedType == type ? Color.black : Color(uiColor: .systemBackground), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct MyEquipmentView: View {
    @ObservedObject var viewModel: PointShopViewModel
    @State private var selectedType: ShopItemType = .title

    private var ownedItems: [ShopItem] {
        viewModel.ownedItems(for: selectedType)
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    equipmentHero
                    categoryPicker

                    if ownedItems.isEmpty {
                        ContentUnavailableView(
                            "尚未擁有\(selectedType.displayName)",
                            systemImage: selectedType.iconName,
                            description: Text("前往武士裝備庫兌換後，就能在這裡套用。")
                        )
                        .frame(maxWidth: .infinity, minHeight: 280)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(ownedItems) { item in
                                EquipmentRow(
                                    item: item,
                                    isEquipped: viewModel.equippedItemID(for: selectedType) == item.id,
                                    isSaving: viewModel.isPurchasing
                                ) {
                                    Task { await viewModel.equip(item) }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("我的裝備")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.loadShop() }
        .alert(viewModel.alertTitle, isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    private var equipmentHero: some View {
        HStack(spacing: 14) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(.black, in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("整備完了，準備出陣")
                    .font(.headline.bold())
                Text("同類型裝備一次只能套用一件。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(ShopItemType.allCases) { type in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { selectedType = type }
                    } label: {
                        Label(type.displayName, systemImage: type.iconName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(selectedType == type ? .white : .primary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 10)
                            .background(selectedType == type ? Color.black : Color(uiColor: .systemBackground), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct MyEquipmentScreen: View {
    @StateObject private var viewModel = PointShopViewModel()

    var body: some View {
        MyEquipmentView(viewModel: viewModel)
    }
}

private struct EquipmentRow: View {
    let item: ShopItem
    let isEquipped: Bool
    let isSaving: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            preview

            VStack(alignment: .leading, spacing: 5) {
                Text(item.name).font(.headline)
                Text(item.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Button(action: action) {
                Text(actionTitle)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(actionForegroundColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(actionBackgroundColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isEquipped || isSaving)
        }
        .padding(13)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(borderColor, lineWidth: borderWidth)
        }
    }

    private var actionTitle: String { isEquipped ? "使用中" : "套用" }
    private var actionForegroundColor: Color { isEquipped ? .primary : .white }
    private var actionBackgroundColor: Color { isEquipped ? Color.black.opacity(0.09) : .black }
    private var borderColor: Color { isEquipped ? Color.black.opacity(0.35) : Color.black.opacity(0.08) }
    private var borderWidth: CGFloat { isEquipped ? 1.5 : 1 }

    @ViewBuilder
    private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
            if let assetName = item.assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(item.type == .journalCover ? 0 : 8)
            } else {
                Image(systemName: item.type.iconName)
                    .font(.title3.weight(.semibold))
            }
        }
        .foregroundStyle(.black)
        .frame(width: 60, height: 60)
    }
}

private struct ShopProductCard: View {
    let item: ShopItem
    let isOwned: Bool
    let canAfford: Bool
    let isPurchasing: Bool
    let purchaseAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            productArtwork

            HStack(alignment: .top, spacing: 6) {
                Text(item.name)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)
                Spacer(minLength: 0)
                if item.isLimited {
                    Text("限定")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 3)
                        .background(.red, in: Capsule())
                }
            }

            Text(item.description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(height: 30, alignment: .top)

            Button(action: purchaseAction) {
                HStack(spacing: 4) {
                    if isOwned {
                        Image(systemName: "checkmark")
                        Text("已擁有")
                    } else {
                        Image(systemName: "p.circle.fill")
                        Text("\(item.cost)")
                    }
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(isOwned ? Color.secondary : Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(buttonColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isOwned || !canAfford || isPurchasing)
        }
        .padding(12)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(isOwned ? Color.black.opacity(0.22) : Color.black.opacity(0.07), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var productArtwork: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .frame(height: 126)

            if let assetName = item.assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(item.type == .journalCover ? 0 : 16)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                VStack(spacing: 8) {
                    Image(systemName: item.type.iconName)
                        .font(.system(size: 30, weight: .medium))
                    Text(item.name)
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .foregroundStyle(.black)
                .padding(12)
            }
        }
    }

    private var buttonColor: Color {
        if isOwned { return Color.black.opacity(0.08) }
        return canAfford ? .black : .gray.opacity(0.35)
    }
}

#Preview {
    NavigationStack {
        PointShopView()
    }
}
