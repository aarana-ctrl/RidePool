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
                    (Text("You have ") + Text("\(have) credits").bold().foregroundStyle(Color.rpYou) + Text(". You earn 10 for every person you say yes to."))
                        .foregroundStyle(Color.rpInk2)
                        .contentTransition(.numericText(value: Double(have)))
                        .animation(.snappy(duration: 0.7), value: have)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 28) {
                        ForEach(ShopItem.catalog) { reward($0, short: $0.creditsRequired - have) }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color.rpGround)
            .navigationTitle("Rewards")
            .sensoryFeedback(.success, trigger: have)
            .alert("Spend \(chosen?.creditsRequired ?? 0) credits?", isPresented: .init(get: { chosen != nil }, set: { if !$0 { chosen = nil } }), presenting: chosen) { item in
                Button("Redeem") { state.redeem(item: item) }
                Button("Not now", role: .cancel) {}
            } message: { Text("You'll have \(have - $0.creditsRequired) left after the \($0.name.lowercased()).") }
        }
    }

    private func reward(_ item: ShopItem, short: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            ArtView("Reward\(item.id)")
                .aspectRatio(4 / 3, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 20))
                .padding(.bottom, 9)
            Text(item.name).font(.headline)
            Text("\(item.creditsRequired) credits").font(.subheadline).foregroundStyle(Color.rpInk2)
            if short > 0 {
                Text("\(short) to go. That's \(((short + 9) / 10).counted("more rider")).").font(.subheadline).foregroundStyle(Color.rpInk3)
            } else {
                Button("Redeem") { chosen = item }.buttonStyle(.rp(wide: true)).padding(.top, 6)
            }
        }
    }
}

#Preview { ShopView().environmentObject(AppState()) }
