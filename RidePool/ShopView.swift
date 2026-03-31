// ShopView.swift – RidePool
// Rewards shop — white card grid on seamless background.

import SwiftUI

struct ShopView: View {
    @EnvironmentObject var state: AppState
    @State private var selectedCategory = "All"
    @State private var confirmItem: ShopItem?
    @State private var showConfirm = false

    private let categories = ["All", "Apparel", "Accessories", "Fun", "Gift Cards", "Tech"]

    private var filteredItems: [ShopItem] {
        selectedCategory == "All"
            ? ShopItem.catalog
            : ShopItem.catalog.filter { $0.category == selectedCategory }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                creditsCard
                categoryFilter
                itemsGrid
                Spacer(minLength: 80)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .background(Color.rpBackground.ignoresSafeArea())
        .navigationTitle("Rewards Shop")
        .navigationBarTitleDisplayMode(.large)
        .confirmationDialog(
            confirmItem.map { "Redeem \($0.name) for \($0.creditsRequired) credits?" } ?? "",
            isPresented: $showConfirm,
            titleVisibility: .visible
        ) {
            if let item = confirmItem {
                Button("Redeem \(item.emoji) \(item.name)") { _ = state.redeem(item: item) }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    // MARK: - Credits summary card

    private var creditsCard: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.rpPrimaryTint)
                    .frame(width: 46, height: 46)
                Image(systemName: "star.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.rpPrimary)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("\(state.currentUser.credits) credits")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Color(.label))
                Text("Earn more by giving rides")
                    .font(.system(size: 13))
                    .foregroundColor(Color(.secondaryLabel))
            }
            Spacer()
        }
        .rpCard()
    }

    // MARK: - Category filter

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(categories, id: \.self) { cat in
                    Button {
                        withAnimation(.spring(response: 0.25)) { selectedCategory = cat }
                    } label: {
                        Text(cat)
                            .font(.system(size: 13, weight: selectedCategory == cat ? .semibold : .regular))
                            .foregroundColor(selectedCategory == cat ? .white : Color(.secondaryLabel))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(selectedCategory == cat ? Color.rpPrimary : Color.rpSurface)
                            .clipShape(Capsule())
                            .shadow(color: selectedCategory == cat
                                ? Color.rpPrimary.opacity(0.20) : Color.black.opacity(0.04),
                                    radius: 6, x: 0, y: 2)
                    }
                }
            }
        }
    }

    // MARK: - Items grid

    private var itemsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(filteredItems) { item in
                ShopItemCard(item: item, canAfford: state.currentUser.credits >= item.creditsRequired) {
                    confirmItem = item
                    showConfirm = true
                }
            }
        }
    }
}

// MARK: - Shop Item Card

private struct ShopItemCard: View {
    let item: ShopItem
    let canAfford: Bool
    let onRedeem: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(item.emoji)
                    .font(.system(size: 32))
                Spacer()
                Text(item.category)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(Color(.secondaryLabel))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.rpBackground)
                    .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(canAfford ? Color(.label) : Color(.secondaryLabel))
                    .lineLimit(2)
                HStack(spacing: 3) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                    Text("\(item.creditsRequired) credits")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(canAfford ? .rpPrimary : Color(.tertiaryLabel))
            }

            Button(canAfford ? "Redeem" : "Locked") {
                if canAfford { onRedeem() }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(canAfford ? .white : Color(.secondaryLabel))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(canAfford ? Color.rpPrimary : Color.rpBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .rpCard(padding: 14, radius: 16)
        .opacity(canAfford ? 1 : 0.65)
    }
}

#Preview {
    NavigationStack { ShopView().environmentObject(AppState()) }
}
