# Money Organizer

A one-screen iPhone app that shows how much of your monthly take-home income is left to save.

Enter your monthly income, add your monthly outflows (rent, bills, food, subscriptions, transport…),
and the app works out what is left each month — in pounds and as a percentage of your income.

<img src="docs/screenshot.png" alt="Money Organizer showing £1,400 left to save each month from £3,000 income and £1,600 outflows" width="320">

## What it does

- **Monthly income (take-home)** — one field at the top.
- **Monthly outflows** — a list of expenses, each with a name and an amount. Add, edit and delete them
  (tap a row to edit, swipe left or use *Delete expense* to remove it). The list header shows the total.
- **Left to save each month** — income minus outflows, shown large at the top with the percentage of
  income it represents. If outflows are bigger than income, it says *Over budget each month* and shows
  the shortfall in red.
- **Saved on the device** — income and expenses are stored in `UserDefaults` on the phone as JSON, so
  they are still there next time the app opens. Nothing is sent anywhere.

Example: £3,000 income − £1,600 outflows = **£1,400 left to save (46.7%)**.

## Run it

Needs Xcode 27.3 with the iOS 27.3 Simulator runtime on a Mac (see `~/Code/SETUP.md`). The app targets
iOS 18 or later and has no dependencies.

### Terminal (how this app was tested)

```sh
cd ~/Code/Projects/money-organizer

# Build for the iPhone 17 simulator
xcodebuild -project MoneyOrganizer.xcodeproj -scheme MoneyOrganizer \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build build

# Boot the simulator, install the app and launch it
xcrun simctl boot "iPhone 17"        # skip if it is already running
xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/MoneyOrganizer.app
xcrun simctl launch booted com.mathushan0.MoneyOrganizer

# See it: save a screenshot of the simulator screen
xcrun simctl io booted screenshot money-organizer.png
```

`build/` is only local build output and is ignored by git. This Mac's Xcode 27.3 has no separate
`Simulator.app` window, so the simulator is driven headlessly with `xcrun simctl` (as above), or by
running the scheme from Xcode.

### In Xcode

1. Open the project: `open MoneyOrganizer.xcodeproj`
2. Pick the **iPhone 17** simulator in the toolbar.
3. Press **Cmd+R**.

## Tests

`MoneyOrganizerUITests` drives the real app in the simulator: it enters income, adds expenses, edits an
amount and a name, deletes one by button and by swipe, checks every savings figure and percentage, and
quits and reopens the app to confirm the data persisted.

```sh
xcodebuild test -project MoneyOrganizer.xcodeproj -scheme MoneyOrganizer \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Files

| Path | What it holds |
| --- | --- |
| `MoneyOrganizer/MoneyOrganizerApp.swift` | App entry point |
| `MoneyOrganizer/Models/Budget.swift` | `Expense` and `Budget`; the savings, total and percentage maths |
| `MoneyOrganizer/Store/BudgetStore.swift` | Loads and saves the budget on the device (`UserDefaults`, JSON) |
| `MoneyOrganizer/Support/Money.swift` | Currency and percentage formatting, parsing typed amounts, currency setting |
| `MoneyOrganizer/Views/ContentView.swift` | The single screen: summary card, income field, outflows list, add button |
| `MoneyOrganizer/Views/SummaryCard.swift` | The headline "Left to save each month" card |
| `MoneyOrganizer/Views/ExpenseFormView.swift` | Add / edit expense sheet, with the delete button |
| `MoneyOrganizer/Assets.xcassets` | App icon slot and the green accent colour |
| `MoneyOrganizerUITests/` | End-to-end UI tests for the flow above |
| `MoneyOrganizer.xcodeproj` | Xcode project and shared scheme |
| `docs/screenshot.png` | Screenshot of the app in the iPhone 17 simulator |

## Changing things

- **Currency** — `Money.swift` has `currencyCode = "GBP"` and `symbol = "£"`; change both to use
  another currency.
- **Percentage** — the share of income left to save (`savings / income × 100`), shown to one decimal
  place at most, in `Budget.savingsPercentage`.
- **Resetting the app's data** — delete the app from the simulator (long-press the icon → Remove App)
  or run `xcrun simctl uninstall booted com.mathushan0.MoneyOrganizer`.

## Rebuild notes

Built from `~/Code/Templates/ios-swiftui-starter` (renamed to `MoneyOrganizer`, bundle ID
`com.mathushan0.MoneyOrganizer`, plus a UI test target). The Xcode project file is plain text and can be
edited by hand. To run on a real iPhone, pick your Apple ID team under Signing & Capabilities.
