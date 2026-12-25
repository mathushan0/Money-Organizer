import SwiftUI

/// Borrowing: a mortgage calculator and a car-finance calculator that share the same maths.
/// Lives inside the Tools tab.
struct BorrowTool: View {
    enum Mode: String, CaseIterable, Hashable {
        case mortgage = "Mortgage"
        case car = "Car finance"

        var icon: String { self == .mortgage ? "house.fill" : "car.fill" }
    }

    private enum Field: Hashable { case price, deposit, rate }

    @State private var mode: Mode = .mortgage
    @State private var mortgagePrice = ""
    @State private var mortgageDeposit = ""
    @State private var mortgageRate = ""
    @State private var mortgageYears = 25
    @State private var carPrice = ""
    @State private var carDeposit = ""
    @State private var carRate = ""
    @State private var carMonths = 48
    @FocusState private var focusedField: Field?

    private let mortgageTerms = [10, 15, 20, 25, 30]
    private let carTerms = [12, 24, 36, 48, 60]

    // MARK: - Values for the current mode

    private var price: Double { Money.double(Money.parse(mode == .mortgage ? mortgagePrice : carPrice) ?? 0) }
    private var deposit: Double { Money.double(Money.parse(mode == .mortgage ? mortgageDeposit : carDeposit) ?? 0) }
    private var rate: Double { Money.double(Money.parse(mode == .mortgage ? mortgageRate : carRate) ?? 0) }
    private var months: Int { mode == .mortgage ? mortgageYears * 12 : carMonths }
    private var quote: LoanQuote? { LoanCalculator.quote(price: price, deposit: deposit, annualRatePercent: rate, months: months) }
    private var idPrefix: String { mode == .mortgage ? "mortgage" : "car" }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                ForEach(Mode.allCases, id: \.self) { option in
                    Button {
                        mode = option
                        focusedField = nil
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: option.icon)
                            Text(option.rawValue)
                        }
                        .font(.roundedBody(16, weight: .heavy))
                        .foregroundStyle(mode == option ? .white : Theme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(mode == option ? Theme.grape : Theme.card)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Theme.ink, lineWidth: 2.5)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("borrowMode-\(option == .mortgage ? "mortgage" : "car")")
                }
            }

            resultCard
            fieldsCard

            Text("A fixed-rate estimate for the whole term. It doesn't include fees, insurance or changes in interest.")
                .font(.roundedBody(13, weight: .medium))
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
                    .accessibilityIdentifier("keyboardDone")
            }
        }
    }

    // MARK: - Result

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            CardLabel("Monthly payment", color: Theme.ink.opacity(0.75))

            Text(quote.map { Money.pence($0.monthlyPayment) } ?? "—")
                .font(.cartoon(44))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .accessibilityIdentifier("\(idPrefix)Monthly")

            if let quote {
                Text("Over \(MonthText.length(quote.months)) · \(Money.string(quote.loan)) borrowed")
                    .font(.roundedBody(15, weight: .heavy))
                    .foregroundStyle(Theme.ink.opacity(0.85))
                    .accessibilityIdentifier("\(idPrefix)TermLine")
            } else {
                Text(mode == .mortgage
                     ? "Enter a property price to see the monthly cost."
                     : "Enter a car price to see the monthly cost.")
                    .font(.roundedBody(15, weight: .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("\(idPrefix)TermLine")
            }

            if let quote {
                VStack(spacing: 6) {
                    resultRow("Loan", Money.string(quote.loan), id: "\(idPrefix)Loan")
                    resultRow("Interest", Money.pence(quote.totalInterest), id: "\(idPrefix)Interest")
                    resultRow("Total cost", Money.pence(quote.totalCost), id: "\(idPrefix)Total")
                    if mode == .mortgage {
                        resultRow("Loan-to-value", Money.percent(quote.loan / price * 100), id: "mortgageLTV")
                    }
                }
                .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .cartoonCard(fill: Theme.sky)
    }

    private func resultRow(_ label: String, _ value: String, id: String) -> some View {
        HStack {
            Text(label)
                .font(.roundedBody(15, weight: .semibold))
                .foregroundStyle(Theme.ink.opacity(0.85))
            Spacer()
            Text(value)
                .font(.roundedBody(16, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .accessibilityIdentifier(id)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.55)))
    }

    // MARK: - Fields

    @ViewBuilder
    private var fieldsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if mode == .mortgage {
                field("Property price", text: $mortgagePrice, identifier: "mortgagePriceField", suffix: "")
                field("Deposit", text: $mortgageDeposit, identifier: "mortgageDepositField", suffix: "")
                field("Interest rate", text: $mortgageRate, identifier: "mortgageRateField", suffix: "%")
                termPicker(options: mortgageTerms, selection: $mortgageYears, unit: "yr", idPrefix: "mortgageTerm")
            } else {
                field("Car price", text: $carPrice, identifier: "carPriceField", suffix: "")
                field("Deposit or part-exchange", text: $carDeposit, identifier: "carDepositField", suffix: "")
                field("APR", text: $carRate, identifier: "carRateField", suffix: "%")
                termPicker(options: carTerms, selection: $carMonths, unit: "mo", idPrefix: "carTerm")
            }
        }
        .padding(16)
        .cartoonCard()
    }

    private func field(_ label: String, text: Binding<String>, identifier: String, suffix: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            CardLabel(label)
            MoneyField(symbol: suffix == "%" ? "" : Money.symbol, text: text, suffix: suffix, identifier: identifier, large: true)
                .focused($focusedField, equals: focused(for: identifier))
        }
    }

    private func focused(for identifier: String) -> Field {
        if identifier.hasSuffix("PriceField") { return .price }
        if identifier.hasSuffix("DepositField") { return .deposit }
        return .rate
    }

    private func termPicker(options: [Int], selection: Binding<Int>, unit: String, idPrefix: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            CardLabel("Term")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { value in
                        ChipButton(title: "\(value)\(unit)", isSelected: selection.wrappedValue == value, compact: true) {
                            selection.wrappedValue = value
                        }
                        .accessibilityIdentifier("\(idPrefix)-\(value)")
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

#Preview {
    BorrowTool().padding(18).background(Theme.cream)
}
