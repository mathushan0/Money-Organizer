# Money Organizer

A cartoon-styled iPhone app for sorting out your money in one place: what is left each month,
the fastest way out of debt, a savings goal, and a few what-if calculators — for you and up to
four other people, each with their own set of figures.

Currency is GBP throughout.

<img src="docs/screens/01-home.png" alt="Home tab: £1,330 left to save each month from £3,000 income and £1,670 outflows" width="260"> <img src="docs/screens/02-debts.png" alt="Debts tab: debt-free in 23 months with £496.78 interest, Credit card and Car loan listed" width="260"> <img src="docs/screens/03-savings.png" alt="Savings tab: Holiday goal, £400 of £2,500 saved, 11 months to go at £200 a month" width="260">

<img src="docs/screens/04-borrowing-mortgage.png" alt="Tools tab, Borrowing: £300,000 mortgage, £30,000 deposit, 4.5% over 25 years → £1,500.75 a month" width="260"> <img src="docs/screens/06-boost.png" alt="Tools tab, Boost: 50/30/20 split and what-if I cut an expense" width="260"> <img src="docs/screens/07-settings.png" alt="Settings tab: two profiles, Me and Sam, with edit and delete buttons" width="260">

<img src="docs/screens/08-profile-picker.png" alt="Select profile picker on relaunch, with the last-used profile marked" width="260">

## The tabs

The app has five tabs across the bottom: **Home**, **Debts**, **Savings**, **Tools** and **Settings**.
(iOS shows at most five tabs, so the two extra calculators share the Tools tab.)

### Home — income, outflows and what's left

- **Monthly income (take-home)** — one field at the top.
- **Monthly outflows** — a list of expenses, each with a name and an amount. Add, edit and delete them
  (tap a row to edit, swipe left or use *Delete expense*). The list header shows the total.
- **Left to save each month** — income minus outflows, shown large with the share of income it
  represents. If outflows are bigger than income, it says *Over budget each month* and shows the
  shortfall in red.

Example: £3,000 income − £1,670 outflows = **£1,330 left to save (44.3%)**.

### Debts — a payoff plan

Enter every debt — credit card, loan, overdraft, car finance — with its **balance**, **APR** and
**minimum monthly payment**. Enter what you can put towards them each month (it starts from your
Home surplus, and a chip offers that surplus in one tap), and the app simulates the payoff:

- **Months to debt-free** and the calendar month it happens, e.g. *Debt-free in 23 months · by November 2028*.
- **Interest paid** over the whole plan and your **total owed** and **minimums**.
- **Payment order** — the avalanche method: every debt gets its minimum, and the rest goes to the
  highest-interest debt first, so you pay the least interest. Shown as *Credit card → Car loan*.
- If the payment is below the sum of the minimums it says so and asks for more; if it never clears,
  it says that too.
- Each debt's own screen has a mini **pay this one off** calculator: type any monthly amount and see
  how many months, the interest and the date it hits zero.

The simulation adds interest monthly (APR ÷ 12), pays minimums, then cascades the remainder down the
interest-ordered list; it gives up if a plan would run past 100 years. A plan assumes the balance and
rate stay as entered (no new spending, no rate changes).

### Savings — a goal and a date

- **Goal** — name, target amount and what is already saved, with a progress bar and percentage.
- **Saving each month** — starts at your Home surplus; change it to any amount.
- Shows **months to go**, the month you get there, how much is left, and what you would need to
  put away each month to be there in a year.

The maths is simple division of the remaining amount by the monthly amount (no interest on the
savings).

### Tools — Borrowing and Boost

One tab, two calculators, switched with the pills at the top.

**Borrowing** — a mortgage calculator and a car-finance calculator sharing the same fixed-rate maths:

- Monthly payment, amount borrowed, total interest, total cost, and loan-to-value for a mortgage.
- Term chips: 10–30 years for a mortgage, 12–60 months for car finance.
- 0% is handled (the loan is split evenly). It is an estimate: no fees, insurance or rate changes.

Example: £300,000 with a £30,000 deposit at 5% over 25 years → £1,578.39 a month, £203,517.93 interest.

**Boost** — two things:

- **The 50 / 30 / 20 rule** — your real income split into needs (50%), wants (30%) and saving (20%),
  with a verdict comparing your actual surplus and outflows against the guide.
- **What if I cut an expense?** — pick one of your expenses, say how much you would cut, and see your
  new monthly surplus, how much more that is a year, and the new percentage of income.

### Settings — profiles

Up to **five profiles**, each holding its own complete set of figures: income, outflows, debts,
debt payment and savings goal. Use one for yourself and one to help a friend plan without touching
your own numbers.

- Every profile has a **name, an emoji avatar and a colour**.
- **Add profile** — creates a fresh empty profile (up to 5; at the limit a note replaces the button).
- **Switch** — tap another profile's row; the app jumps to Home showing that profile's numbers.
- **Rename** (pencil) — change the name, avatar and colour.
- **Delete** (bin) — asks first; the last remaining profile can't be deleted. Deleting the profile
  you're using moves you to another one.
- **The last-used profile is remembered.** On launch with more than one profile the app opens on
  the **Select profile** picker, with the last one marked *LAST USED*, and one tap opens it.

Everything is stored on the device in `UserDefaults` — nothing is sent anywhere. The first launch
after updating from the single-budget version migrates the old income, expenses, debts and savings
goal into the first profile ("Me"), so nothing entered before is lost.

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
`Simulator.app` window; to show a booted simulator window on screen use Device Hub
(`/Applications/Xcode.app/Contents/Applications/DeviceHub.app`), or run the scheme from Xcode.

### In Xcode

1. Open the project: `open MoneyOrganizer.xcodeproj`
2. Pick the **iPhone 17** simulator in the toolbar.
3. Press **Cmd+R**.

## Tests

`MoneyOrganizerUITests` drives the real app in the iPhone 17 simulator:

- **Home** — enter income, add expenses, edit an amount and a name, delete by button and by swipe,
  check every savings figure and percentage, and relaunch to confirm persistence.
- **Debts** — a two-debt payoff plan (months, interest, order), the single-debt calculator, and
  persistence of the debts and the chosen payment.
- **Savings** — goal, monthly amount, months to go, the one-year hint, and persistence.
- **Tools** — mortgage and car-finance maths including term changes; the 50/30/20 amounts and
  verdict; the what-if cut.
- **Profiles** — two profiles keep separate data, switching swaps the figures, relaunch opens the
  picker and enters the chosen profile with its data; five-profile limit, rename, delete down to
  one, and the last profile can't be deleted.
- **Screenshots** — seeds a realistic budget and saves a picture of every tab plus Settings and the
  picker (the images in `docs/screens/`).

```sh
xcodebuild test -project MoneyOrganizer.xcodeproj -scheme MoneyOrganizer \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

The whole suite takes about 12 minutes. To run one test, add
`-only-testing:MoneyOrganizerUITests/MoneyOrganizerUITests/testProfilesKeepSeparateDataAndSwitch`.

Test runs launch with `-reset-money`, which wipes the saved profiles so every run starts clean.

## Files

| Path | What it holds |
| --- | --- |
| `MoneyOrganizer/MoneyOrganizerApp.swift` | App entry point; creates the one store |
| `MoneyOrganizer/Models/Budget.swift` | `Expense` and `Budget`; savings, total and percentage maths |
| `MoneyOrganizer/Models/Debt.swift` | `Debt`, `PayoffPlan`, the avalanche simulation and per-debt calculator |
| `MoneyOrganizer/Models/SavingsGoal.swift` | `SavingsGoal`; progress, months to reach, monthly needed |
| `MoneyOrganizer/Models/Profile.swift` | `Profile` (one person's whole dataset), `ProfileLook` (avatars, colours, limit), `ProfileAvatar` |
| `MoneyOrganizer/Store/ProfilesStore.swift` | Loads, migrates and saves all profiles (JSON in `UserDefaults`); switching, adding, renaming, deleting |
| `MoneyOrganizer/Support/Money.swift` | GBP formatting, parsing typed amounts, percentages |
| `MoneyOrganizer/Support/LoanMath.swift` | Mortgage / car-finance repayment and quote maths |
| `MoneyOrganizer/Support/MonthText.swift` | "March 2028" and "2 years 6 months" text |
| `MoneyOrganizer/Support/Theme.swift` | Cartoon look: colours, rounded type, sticker cards, chunky buttons, progress bar |
| `MoneyOrganizer/Support/ResetFlag.swift` | The `-reset-money` launch flag used by tests |
| `MoneyOrganizer/Views/ContentView.swift` | The five tabs, the profile-switch reset and the launch picker |
| `MoneyOrganizer/Views/HomeView.swift` | Home tab: summary, income field, outflows list |
| `MoneyOrganizer/Views/SummaryCard.swift` | The headline "Left to save each month" card |
| `MoneyOrganizer/Views/ExpenseFormView.swift` | Add / edit expense sheet |
| `MoneyOrganizer/Views/DebtsView.swift` | Debts tab: payoff plan, payment field, debt list |
| `MoneyOrganizer/Views/DebtFormView.swift` | Add / edit debt sheet with the per-debt calculator |
| `MoneyOrganizer/Views/SavingsView.swift` | Savings tab: goal card and fields |
| `MoneyOrganizer/Views/ToolsView.swift` | Tools tab: Borrowing / Boost switch |
| `MoneyOrganizer/Views/BorrowTool.swift` | Mortgage and car-finance calculator |
| `MoneyOrganizer/Views/BoostTool.swift` | 50/30/20 rule and the what-if expense cut |
| `MoneyOrganizer/Views/SettingsView.swift` | Settings tab: profile list, add, rename, delete |
| `MoneyOrganizer/Views/ProfileFormView.swift` | Add / edit profile sheet (name, avatar, colour) |
| `MoneyOrganizer/Views/SelectProfileView.swift` | The "Select profile" picker shown at launch with 2+ profiles |
| `MoneyOrganizer/Assets.xcassets` | App icon slot and accent colour |
| `MoneyOrganizerUITests/` | End-to-end UI tests for everything above |
| `MoneyOrganizer.xcodeproj` | Xcode project and shared scheme |
| `docs/screens/` | Screenshots of every tab, Settings and the picker |

## Changing things

- **Currency** — `Money.swift` has `currencyCode = "GBP"` and `symbol = "£"`; change both.
- **Profile limit** — `ProfileLook.maxProfiles` (5). Avatars and colours are the lists beside it.
- **Saving storage** — `ProfilesStore` holds everything in one JSON blob under
  `money-organizer.profiles.v1`; the old single-budget keys (`…budget.v1`, `…debts.v1`, `…savings.v1`)
  are read once on upgrade and then removed.
- **Resetting the app's data** — delete the app from the simulator (long-press the icon → Remove App)
  or run `xcrun simctl uninstall booted com.mathushan0.MoneyOrganizer`.

## Rebuild notes

Built from `~/Code/Templates/ios-swiftui-starter` (renamed to `MoneyOrganizer`, bundle ID
`com.mathushan0.MoneyOrganizer`, plus a UI test target). The Xcode project uses file-system
synchronised groups, so new files in `MoneyOrganizer/` are picked up without editing the project
file. To run on a real iPhone, pick your Apple ID team under Signing & Capabilities.
