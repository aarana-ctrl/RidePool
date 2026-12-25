// ShopView.swift – RidePool
// Spend the credits you earn by driving people.

import SwiftUI

struct ShopView: View {
    @EnvironmentObject private var state: AppState
    @State private var chosen: ShopItem?

    var body: some View {
        let have = state.currentUser.credits
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 44) {
                    VStack(alignment: .leading, spacing: 8) {
                        BigTitle("Rewards").padding(.bottom, 24)
                        Text("\(have) credits").font(.title2.weight(.bold)).tracking(-0.5)
                            .contentTransition(.numericText(value: Double(have)))
                            .animation(.snappy(duration: 0.7), value: have)
                        Text("Earn 10 for each person you drive.").foregroundStyle(Color.rpInk3)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 22, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 44) {
                        ForEach(ShopItem.catalog) { reward($0, have: have) }
                    }
                }
                .padding(.horizontal, .gutter)
                .padding(.top, 48)
                .padding(.bottom, 48)
            }
            .tabPage()
            .navigationTitle("Rewards")
            .sheet(item: $chosen) { RedeemSheet(item: $0, have: have) }
        }
    }

    /// One line under each: what it costs, or that you can have it. Out of reach is dimmed.
    @ViewBuilder private func reward(_ item: ShopItem, have: Int) -> some View {
        let canHave = have >= item.creditsRequired
        let card = VStack(alignment: .leading, spacing: 6) {
            ArtView("Reward\(item.id)")
                .aspectRatio(1, contentMode: .fit)
                .saturation(canHave ? 1 : 0.4).opacity(canHave ? 1 : 0.5)
                .clipShape(.rect(cornerRadius: 24))
                .padding(.bottom, 12)
            Text(item.name).font(.headline).foregroundStyle(canHave ? Color.rpInk : .rpInk2)
            Text(canHave ? "Redeem for \(item.creditsRequired)" : "\(item.creditsRequired) credits")
                .font(.subheadline.weight(canHave ? .semibold : .regular))
                .foregroundStyle(canHave ? Color.rpInk : .rpInk3)
        }
        .contentShape(.rect)
        if canHave { Button { chosen = item } label: { card }.buttonStyle(.plain) } else { card.accessibilityElement(children: .combine) }
    }
}

private struct RedeemSheet: View {
    let item: ShopItem
    let have: Int
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var before = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            HStack(spacing: 20) {
                ArtView("Reward\(item.id)").frame(width: 92, height: 92).clipShape(.rect(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 8) {
                    Text(item.name).font(.title2.weight(.bold)).tracking(-0.5)
                    Text("You'll have \(max(before - item.creditsRequired, 0)) credits left.").foregroundStyle(Color.rpInk2)
                }
            }
            SlideToConfirm(label: "Slide to spend \(item.creditsRequired)", done: "It's yours", spoken: "Spend \(item.creditsRequired) credits on \(item.name)") {
                await state.redeem(item: item)
            } finished: { dismiss() }
        }
        .padding(.gutter)
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, 14)
        .foregroundStyle(Color.rpInk)
        .onAppear { before = have }
        .presentationDetents([.height(260)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.rpSurface)
        .toastOverlay(message: state.toastMessage)
    }
}

#Preview { ShopView().environmentObject(AppState()) }
