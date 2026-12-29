import SwiftUI

struct VintedView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var tab = 0
    @State private var search = ""
    @State private var edit: VintedProduct?
    var stock: [VintedProduct] { store.archive.vintedProducts.filter { !$0.isSold } }
    var sold: [VintedProduct] { store.archive.vintedProducts.filter(\.isSold) }
    var queue: [VintedProduct] { stock.filter { $0.publishedAt.isEmpty }.sorted { ($0.publishDate.isEmpty ? "9999" : $0.publishDate) < ($1.publishDate.isEmpty ? "9999" : $1.publishDate) } }
    var visible: [VintedProduct] {
        let list = tab == 1 ? sold.sorted { $0.soldAt > $1.soldAt } : tab == 2 ? queue : stock
        return list.filter { search.isEmpty || ($0.title + " " + $0.brand + " " + $0.sku).localizedCaseInsensitiveContains(search) }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack { Text("Vinted").font(.largeTitle.bold()); Spacer(); Button { edit = VintedProduct(purchaseDate: Days.key()) } label: { Image(systemName: "plus.circle.fill").font(.title) } }
                HStack {
                    metric("In inventario", "\(stock.count)")
                    metric("Margine netto", euro(sold.reduce(0) { $0 + $1.profit }))
                }
                HStack {
                    metric("Capitale", euro(stock.reduce(0) { $0 + $1.cost + $1.extraCost }))
                    metric("Ricavi", euro(sold.reduce(0) { $0 + $1.salePrice }))
                }
                Picker("Sezione", selection: $tab) {
                    Text("Prodotti").tag(0); Text("Vendite").tag(1); Text("Pubblicazioni").tag(2)
                }.pickerStyle(.segmented)
                TextField("Cerca prodotto o marca", text: $search).padding(12).background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                if visible.isEmpty { EmptyState(message: "Nessun prodotto in questa sezione.") }
                ForEach(visible) { p in
                    Button { edit = p } label: {
                        HStack(alignment: .top) {
                            Image(systemName: p.isSold ? "checkmark.circle.fill" : "shippingbox").foregroundStyle(Theme.red).font(.title2)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(p.title).font(.headline)
                                Text([p.brand,p.size,p.status].filter { !$0.isEmpty }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
                                if !p.publishDate.isEmpty && p.publishedAt.isEmpty && !p.isSold { Text("Pubblica: " + Days.label(p.publishDate) + " " + p.publishTime).font(.caption).foregroundStyle(Theme.red) }
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text(euro(p.isSold ? p.salePrice : p.askPrice)).font(.subheadline.bold())
                                if p.isSold { Text(euro(p.profit)).font(.caption).foregroundStyle(p.profit >= 0 ? Color.green : Theme.red) }
                            }
                        }.foregroundStyle(.white).panel()
                    }.buttonStyle(.plain)
                }
            }.padding(16)
        }.sheet(item: $edit) { ProductEditor(item: $0) }
    }
    func metric(_ title: String, _ amount: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(amount).font(.title3.bold()).minimumScaleFactor(0.6).lineLimit(1)
        }.panel()
    }
}
struct OptionalDay: View {
    let title: String
    @Binding var value: String
    var body: some View {
        Toggle(title, isOn: Binding(get: { !value.isEmpty }, set: { value = $0 ? Days.key() : "" }))
        if !value.isEmpty { DatePicker("Data", selection: dateBinding($value), displayedComponents: .date) }
    }
}
struct ProductEditor: View {
    @EnvironmentObject var store: PlannerStore
    @Environment(\.dismiss) var dismiss
    @State var item: VintedProduct
    @State private var confirm = false
    var valid: Bool {
        isNonempty(item.title) && [item.cost,item.extraCost,item.askPrice,item.salePrice,item.saleCost].allSatisfy { $0.isFinite && $0 >= 0 && $0 <= 100000000 } &&
        (item.publishTime.isEmpty || !item.publishDate.isEmpty) &&
        (item.soldAt.isEmpty || (item.soldAt <= Days.key() && (item.publishedAt.isEmpty || item.soldAt >= item.publishedAt)))
    }
    var body: some View {
        EditNavigation(title: "Prodotto", save: {
            if item.publishDate.isEmpty { item.publishTime = "" }
            if item.soldAt.isEmpty { item.salePrice = 0; item.saleCost = 0; item.shipped = false; item.delivered = false }
            if item.delivered { item.shipped = true }
            if store.update({ a in
                if let i = a.vintedProducts.firstIndex(where: { $0.id == item.id }) { a.vintedProducts[i] = item } else { a.vintedProducts.append(item) }
            }) { dismiss() }
        }, canSave: valid) {
            Form {
                Section("Prodotto") {
                    TextField("Nome", text: $item.title)
                    TextField("Marca", text: $item.brand)
                    TextField("Categoria", text: $item.category)
                    TextField("Taglia", text: $item.size)
                    TextField("Condizione", text: $item.condition)
                    TextField("Codice / SKU", text: $item.sku)
                    TextField("Fornitore", text: $item.supplier)
                    OptionalDay(title: "Data acquisto", value: $item.purchaseDate)
                    moneyField("Costo (€)", $item.cost)
                    moneyField("Costi extra (€)", $item.extraCost)
                    moneyField("Prezzo richiesto (€)", $item.askPrice)
                    TextField("Note", text: $item.notes, axis: .vertical)
                }
                Section("Pubblicazione") {
                    OptionalDay(title: "Programmata", value: Binding(get: { item.publishDate }, set: { item.publishDate = $0; if $0.isEmpty { item.publishTime = "" } }))
                    if !item.publishDate.isEmpty {
                        Toggle("Orario", isOn: Binding(get: { !item.publishTime.isEmpty }, set: { item.publishTime = $0 ? "17:00" : "" }))
                        if !item.publishTime.isEmpty { DatePicker("Ora", selection: timeBinding($item.publishTime), displayedComponents: .hourAndMinute) }
                    }
                    OptionalDay(title: "Pubblicato", value: $item.publishedAt)
                }
                Section("Vendita") {
                    OptionalDay(title: "Venduto", value: Binding(get: { item.soldAt }, set: { val in if item.soldAt.isEmpty && !val.isEmpty { item.salePrice = item.askPrice }; item.soldAt = val }))
                    if item.isSold {
                        moneyField("Prezzo di vendita (€)", $item.salePrice)
                        moneyField("Costi vendita (€)", $item.saleCost)
                        Toggle("Spedito", isOn: $item.shipped)
                        Toggle("Consegnato", isOn: $item.delivered)
                        HStack { Text("Margine netto"); Spacer(); Text(euro(item.profit)).foregroundStyle(item.profit >= 0 ? Color.green : Theme.red).bold() }
                    }
                }
                if store.archive.vintedProducts.contains(where: { $0.id == item.id }) { Button("Elimina prodotto", role: .destructive) { confirm = true } }
            }
        }.confirmationDialog("Eliminare il prodotto e la vendita?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) { if store.update({ $0.vintedProducts.removeAll { $0.id == item.id } }) { dismiss() } }
        }
    }
    func moneyField(_ title: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(title); Spacer()
            TextField("0", value: value, format: .number.precision(.fractionLength(0...2))).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }
}
