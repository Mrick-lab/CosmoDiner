import SwiftUI

struct ShopView: View {
    @EnvironmentObject var model: GameModel
    @Environment(\.dismiss) private var dismiss
    @State private var tab: ShopTab
    @State private var confirmReset = false

    init(tab: ShopTab) {
        _tab = State(initialValue: tab)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Section", selection: $tab) {
                    ForEach(ShopTab.allCases) { t in
                        Text(t.title).tag(t)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                List {
                    content
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle(model.isInfinite ? "∞ $" : formatMoney(model.money))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .menu: menuSection
        case .staff: staffSection
        case .room: roomSection
        case .settings: settingsSection
        }
    }

    private func costLabel(_ cost: Double) -> String {
        model.isInfinite ? "Gratuit" : formatMoney(cost)
    }

    // MARK: Menu

    private var menuSection: some View {
        Section(header: Text("Plats — chaque client paie son plat")) {
            ForEach(Catalog.dishes.indices, id: \.self) { i in
                dishRow(i)
            }
        }
    }

    @ViewBuilder
    private func dishRow(_ i: Int) -> some View {
        let dish = Catalog.dishes[i]
        let lvl = model.level(ofDish: i)
        let cost = model.dishCost(i)
        if lvl > 0 {
            UpgradeRow(
                emoji: dish.emoji,
                title: "\(dish.name) · niv. \(lvl)",
                subtitle: "\(formatMoney(model.price(ofDish: i))) par client · cuisson \(formatSeconds(dish.cookTime))",
                buttonLabel: costLabel(cost),
                enabled: model.canAfford(cost)
            ) { model.buyDish(i) }
        } else if i == model.nextLockedDish {
            UpgradeRow(
                emoji: dish.emoji,
                title: dish.name,
                subtitle: "Nouveau plat ! \(formatMoney(dish.basePrice * model.decorMultiplier)) par client",
                buttonLabel: "🔓 " + costLabel(cost),
                enabled: model.canAfford(cost)
            ) { model.buyDish(i) }
        } else {
            HStack(spacing: 12) {
                Text("🔒").font(.system(size: 34))
                Text("Plat mystère").foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: Équipe

    private var staffSection: some View {
        Section(header: Text("Ton équipe")) {
            UpgradeRow(
                emoji: "🧑‍🍳",
                title: "Chefs · niv. \(model.data.chefLevel)",
                subtitle: String(format: "Vitesse de cuisson ×%.1f", model.cookSpeed),
                buttonLabel: costLabel(model.chefCost),
                enabled: model.canAfford(model.chefCost)
            ) { model.buyChef() }

            UpgradeRow(
                emoji: "🤵",
                title: "Serveurs · niv. \(model.data.waiterLevel)",
                subtitle: "Un client toutes les \(formatSeconds(model.spawnInterval))",
                buttonLabel: costLabel(model.waiterCost),
                enabled: model.canAfford(model.waiterCost)
            ) { model.buyWaiter() }
        }
    }

    // MARK: Salle

    private var roomSection: some View {
        Section(header: Text("Ta salle")) {
            let isMax = model.data.tables >= GameModel.maxTables
            UpgradeRow(
                emoji: "🛸",
                title: "Tables · \(model.data.tables)/\(GameModel.maxTables)",
                subtitle: "Plus de places pour les clients",
                buttonLabel: isMax ? "MAX" : costLabel(model.tableCost),
                enabled: !isMax && model.canAfford(model.tableCost)
            ) { model.buyTable() }

            UpgradeRow(
                emoji: "🪐",
                title: "Déco cosmique · niv. \(model.data.decorLevel)",
                subtitle: String(format: "Tous les prix ×%.2f", model.decorMultiplier),
                buttonLabel: costLabel(model.decorCost),
                enabled: model.canAfford(model.decorCost)
            ) { model.buyDecor() }
        }
    }

    // MARK: Options

    @ViewBuilder
    private var settingsSection: some View {
        Section(header: Text("Triche")) {
            Toggle(isOn: Binding(get: { model.isInfinite }, set: { model.setInfiniteMoney($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("♾️ Argent infini").font(.headline)
                    Text("Tout devient gratuit dans les boutiques")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }

        Section(header: Text("Statistiques")) {
            statRow("Clients servis", "\(model.data.customersServed)")
            statRow("Argent gagné au total", formatMoney(model.data.totalEarned))
            statRow("Revenus estimés", "\(formatMoney(model.incomePerSecond)) / s")
        }

        Section {
            Button("Recommencer à zéro", role: .destructive) {
                confirmReset = true
            }
            .confirmationDialog("Effacer toute ta partie ?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Tout effacer", role: .destructive) { model.resetGame() }
                Button("Annuler", role: .cancel) {}
            }
        }
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundColor(.secondary)
        }
    }
}

struct UpgradeRow: View {
    let emoji: String
    let title: String
    let subtitle: String
    let buttonLabel: String
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(emoji).font(.system(size: 34))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundColor(.secondary)
            }
            Spacer(minLength: 8)
            Button(action: action) {
                Text(buttonLabel)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(enabled ? Color.green : Color.gray.opacity(0.4)))
                    .foregroundColor(.white)
            }
            .buttonStyle(.borderless)
            .disabled(!enabled)
        }
        .padding(.vertical, 4)
    }
}
