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
                VStack(alignment: .leading, spacing: 26) {
                    (Text("You have ") + Text("\(have) credits").bold().foregroundStyle(Color.rpInk) + Text(". You earn 10 for every person you say yes to."))
                        .foregroundStyle(Color.rpInk2)
                        .contentTransition(.numericText(value: Double(have)))
                        .animation(.snappy(duration: 0.7), value: have)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 32) {
                        ForEach(ShopItem.catalog) { reward($0, have: have) }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
            .background(Color.rpGround)
            .navigationTitle("Rewards")
            .sheet(item: $chosen) { RedeemSheet(item: $0, have: have) }
        }
    }

    private func reward(_ item: ShopItem, have: Int) -> some View {
        let short = item.creditsRequired - have
        return VStack(alignment: .leading, spacing: 3) {
            ArtView("Reward\(item.id)")
                .aspectRatio(1, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 22))
                .padding(.bottom, 10)
            Text(item.name).font(.headline)
            Text("\(item.creditsRequired) credits" + (short > 0 ? ", \(short) to go" : "")).font(.subheadline).foregroundStyle(Color.rpInk3)
            if short > 0 {
                ToGo(progress: Double(have) / Double(item.creditsRequired)).padding(.top, 10)
            } else {
                Button("Redeem") { chosen = item }.buttonStyle(.rp(.line)).padding(.top, 8).accessibilityLabel("Redeem \(item.name)")
            }
        }
    }
}

/// How far along you are, on the same line as a route.
private struct ToGo: View {
    let progress: Double

    var body: some View {
        HStack(spacing: 0) {
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Color.rpRaised
                    Color.rpRed.frame(width: box.size.width * progress)
                }
            }
            .frame(height: 2)
            Circle().strokeBorder(Color.rpBorder, lineWidth: 2).frame(width: 10, height: 10)
        }
        .accessibilityHidden(true)
    }
}

private struct RedeemSheet: View {
    let item: ShopItem
    let have: Int
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var before = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 16) {
                ArtView("Reward\(item.id)").frame(width: 92, height: 92).clipShape(.rect(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name).font(.title2.weight(.bold)).tracking(-0.5)
                    Text("You'll have \(max(before - item.creditsRequired, 0)) credits left.").foregroundStyle(Color.rpInk2)
                }
            }
            SlideToConfirm(label: "Slide to spend \(item.creditsRequired)", done: "It's yours", spoken: "Spend \(item.creditsRequired) credits on \(item.name)") {
                await state.redeem(item: item)
            } finished: { dismiss() }
        }
        .padding(20)
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, 14)
        .foregroundStyle(Color.rpInk)
        .onAppear { before = have }
        .presentationDetents([.height(225)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.rpSurface)
        .toastOverlay(message: state.toastMessage)
    }
}

#Preview { ShopView().environmentObject(AppState()) }
