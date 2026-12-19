import SwiftUI
import SpriteKit

enum ShopTab: String, CaseIterable, Identifiable {
    case menu, staff, room, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .menu: return "Menu"
        case .staff: return "Équipe"
        case .room: return "Salle"
        case .settings: return "Options"
        }
    }

    var emoji: String {
        switch self {
        case .menu: return "🍔"
        case .staff: return "🧑‍🍳"
        case .room: return "🪐"
        case .settings: return "⚙️"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var model: GameModel
    @State private var openTab: ShopTab?

    var body: some View {
        ZStack {
            SpriteView(scene: model.scene)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                hud
                Spacer()
                tabBar
            }
            .padding(.horizontal, 12)
        }
        .sheet(item: $openTab) { tab in
            ShopView(tab: tab)
                .environmentObject(model)
                .presentationDetents([.medium, .large])
        }
        .alert("Bon retour ! 🚀", isPresented: offlineBinding) {
            Button("Super !", role: .cancel) {}
        } message: {
            Text("Ton équipe a gagné \(formatMoney(model.offlineEarnings)) pendant ton absence.")
        }
    }

    private var offlineBinding: Binding<Bool> {
        Binding(
            get: { model.offlineEarnings > 0 },
            set: { newValue in if !newValue { model.offlineEarnings = 0 } }
        )
    }

    private var hud: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("COSMO DINER")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(.cyan)
                Text(model.isInfinite ? "∞ $" : formatMoney(model.money))
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundColor(.yellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("+\(formatMoney(model.incomePerSecond)) / s")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.8))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                if model.isInfinite {
                    Text("♾️ Argent infini")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.purple))
                }
                Text("👽 \(model.data.customersServed) servis")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                Text("Touche un client pour le servir !")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }
            .foregroundColor(.white)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.55)))
    }

    private var tabBar: some View {
        HStack(spacing: 8) {
            ForEach(ShopTab.allCases) { tab in
                Button {
                    openTab = tab
                } label: {
                    VStack(spacing: 2) {
                        Text(tab.emoji).font(.system(size: 26))
                        Text(tab.title).font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundColor(.white)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.32, green: 0.22, blue: 0.62)))
                    .overlay(alignment: .topTrailing) {
                        if hasDeal(tab) {
                            Circle().fill(Color.red).frame(width: 12, height: 12).offset(x: -6, y: 6)
                        }
                    }
                }
            }
        }
        .padding(.bottom, 4)
    }

    /// Point rouge quand un achat est possible dans l'onglet.
    private func hasDeal(_ tab: ShopTab) -> Bool {
        if model.isInfinite { return false }
        let m = model.money
        switch tab {
        case .menu:
            if let next = model.nextLockedDish, m >= model.dishCost(next) { return true }
            return model.unlockedDishes.contains { m >= model.dishCost($0) }
        case .staff:
            return m >= model.chefCost || m >= model.waiterCost
        case .room:
            return (model.data.tables < GameModel.maxTables && m >= model.tableCost) || m >= model.decorCost
        case .settings:
            return false
        }
    }
}
