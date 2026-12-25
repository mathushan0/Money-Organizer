import XCTest

final class MoneyOrganizerUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Home (the original screen)

    /// Enters income, adds expenses, edits them, deletes one, and checks the data survives a relaunch.
    func testIncomeExpensesEditDeleteAndPersistence() throws {
        let app = launchFresh()

        let savings = app.staticTexts["savingsAmount"]
        XCTAssertTrue(savings.waitForExistence(timeout: 15), "The summary card should show on launch")
        XCTAssertEqual(savings.label, "£0")

        setIncome(app, "3000")
        waitUntil(savings, hasLabel: "£3,000")
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "100% of your income")

        // Add expenses.
        addExpense(app, name: "Rent", amount: "1200")
        waitUntil(savings, hasLabel: "£1,800")
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "60% of your income")

        addExpense(app, name: "Food", amount: "350")
        addExpense(app, name: "Transport", amount: "120")
        waitUntil(savings, hasLabel: "£1,330") // 3,000 - 1,670
        XCTAssertEqual(app.staticTexts["totalOutflows"].label, "£1,670")
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "44.3% of your income")

        // Edit an amount: Food 350 -> 400.
        app.buttons["expenseRow-Food"].tap()
        replaceText(app, app.textFields["expenseAmountField"], with: "400")
        app.buttons["saveExpenseButton"].tap()
        waitUntil(savings, hasLabel: "£1,280") // 3,000 - 1,720
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "42.7% of your income")

        // Edit a name: Rent -> Rent & bills.
        app.buttons["expenseRow-Rent"].tap()
        replaceText(app, app.textFields["expenseNameField"], with: "Rent & bills")
        app.buttons["saveExpenseButton"].tap()
        XCTAssertTrue(app.buttons["expenseRow-Rent & bills"].waitForExistence(timeout: 5))

        // Delete an expense from its edit screen: Transport 120.
        app.buttons["expenseRow-Transport"].tap()
        app.buttons["deleteExpenseButton"].tap()
        waitUntil(savings, hasLabel: "£1,400") // 3,000 - 1,600
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "46.7% of your income")
        XCTAssertFalse(app.buttons["expenseRow-Transport"].exists)

        // Quit and reopen: the income and expenses are still there.
        app.terminate()
        app.launchArguments = []
        app.launch()

        XCTAssertTrue(app.staticTexts["savingsAmount"].waitForExistence(timeout: 15))
        XCTAssertEqual(app.staticTexts["savingsAmount"].label, "£1,400")
        XCTAssertEqual(app.textFields["incomeField"].value as? String, "3000")
        XCTAssertTrue(app.buttons["expenseRow-Rent & bills"].exists)
        XCTAssertTrue(app.buttons["expenseRow-Food"].exists)
        XCTAssertFalse(app.buttons["expenseRow-Transport"].exists)
    }

    /// When outflows are bigger than income, the app says so and shows a negative figure.
    func testOverBudgetIsShownClearly() throws {
        let app = launchFresh()

        let savings = app.staticTexts["savingsAmount"]
        XCTAssertTrue(savings.waitForExistence(timeout: 15))

        setIncome(app, "1000")
        addExpense(app, name: "Rent", amount: "1500")
        waitUntil(savings, hasLabel: "-£500")
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "-50% of your income")
        XCTAssertTrue(app.staticTexts["Over budget each month"].exists)
    }

    /// Swiping left on a row deletes it.
    func testSwipeLeftToDelete() throws {
        let app = launchFresh()

        let savings = app.staticTexts["savingsAmount"]
        XCTAssertTrue(savings.waitForExistence(timeout: 15))

        setIncome(app, "500")
        addExpense(app, name: "Food", amount: "200")
        waitUntil(savings, hasLabel: "£300")

        app.buttons["expenseRow-Food"].swipeLeft()
        let deleteButton = app.buttons["Delete"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5))
        deleteButton.tap()

        waitUntil(savings, hasLabel: "£500")
        XCTAssertFalse(app.buttons["expenseRow-Food"].exists)
    }

    // MARK: - Debts

    /// Two debts, a payoff plan from the income surplus, the single-card calculator and persistence.
    func testDebtPayoffPlanCalculatorAndPersistence() throws {
        let app = launchFresh()

        setIncome(app, "3000")
        addExpense(app, name: "Rent", amount: "1200") // surplus 1,800

        openTab(app, "Debts")
        XCTAssertTrue(app.staticTexts["debtPlanMonths"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["debtPlanMonths"].label, "Add a debt and I'll map the fastest way out.")

        // Credit card: £1,200 at 24% APR, £25 minimum.
        addDebt(app, name: "Credit Card", balance: "1200", apr: "24", minimum: "25")

        // The payment starts at the surplus from Home, so this clears in one month.
        reveal(app, app.staticTexts["debtPlanMonths"])
        waitUntil(app.staticTexts["debtPlanMonths"], hasLabel: "Debt-free in 1 month")
        XCTAssertEqual(app.staticTexts["debtPlanOrder"].label, "Highest interest first: Credit Card")

        // Pay £200 a month: 7 months and £91.57 interest.
        replaceAfterReveal(app, field: app.textFields["debtPaymentField"], with: "200")
        dismissKeyboard(app)
        waitUntil(app.staticTexts["debtPlanMonths"], hasLabel: "Debt-free in 7 months")
        waitUntil(app.staticTexts["debtPlanDetail"], labelBeginsWith: "£91.57 interest")

        // Add a second debt: £5,000 at 6%, £100 minimum.
        addDebt(app, name: "Car loan", balance: "5000", apr: "6", minimum: "100")
        reveal(app, app.staticTexts["debtPlanMonths"])
        waitUntil(app.staticTexts["debtPlanMonths"], hasLabel: "Debt-free in 35 months")
        waitUntil(app.staticTexts["debtPlanDetail"], labelBeginsWith: "£715.13 interest")
        XCTAssertEqual(app.staticTexts["debtPlanOrder"].label, "Highest interest first: Credit Card → Car loan")
        XCTAssertEqual(app.staticTexts["totalDebt"].label, "£6,200")

        // Open the credit card: its own calculator starts at the minimum (163 months at 24%).
        reveal(app, app.buttons["debtRow-Credit Card"])
        app.buttons["debtRow-Credit Card"].tap()
        let calcResult = app.staticTexts["debtCalcResult"]
        XCTAssertTrue(calcResult.waitForExistence(timeout: 5))
        waitUntil(calcResult, hasLabel: "13 years 7 months · £2,863.76 interest")

        // Paying £100 a month clears it in 14 months with £185.98 interest.
        replaceText(app, app.textFields["debtCalcPaymentField"], with: "100")
        waitUntil(calcResult, hasLabel: "1 year 2 months · £185.98 interest")
        waitUntil(app.staticTexts["debtCalcDate"], labelBeginsWith: "Zero by ")
        app.buttons["Cancel"].tap()

        // Quit and reopen: debts and the chosen payment are still there.
        app.terminate()
        app.launchArguments = []
        app.launch()

        XCTAssertTrue(app.staticTexts["savingsAmount"].waitForExistence(timeout: 15))
        openTab(app, "Debts")
        waitUntil(app.staticTexts["debtPlanMonths"], hasLabel: "Debt-free in 35 months")
        XCTAssertEqual(app.textFields["debtPaymentField"].value as? String, "200")
        reveal(app, app.buttons["debtRow-Car loan"])
        XCTAssertTrue(app.buttons["debtRow-Credit Card"].exists)
    }

    // MARK: - Savings

    /// A goal, the monthly amount, months to go, what a year would need, and persistence.
    func testSavingsGoalMonthsAndPersistence() throws {
        let app = launchFresh()

        setIncome(app, "3000") // no expenses, so £3,000 a month is free to save
        openTab(app, "Savings")

        XCTAssertTrue(app.staticTexts["savingsMonthsLabel"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["savingsMonthsLabel"].label, "What are you saving for?")

        // Goal: Holiday, £6,000. The monthly amount starts at the Home surplus (£3,000) -> 2 months.
        type(app, app.textFields["savingsGoalNameField"], "Holiday")
        replaceAfterReveal(app, field: app.textFields["savingsTargetField"], with: "6000")
        dismissKeyboard(app)
        waitUntil(app.staticTexts["savingsMonthsLabel"], hasLabel: "2 months to go")
        XCTAssertEqual(app.staticTexts["savingsProgressLabel"].label, "£0 of £6,000 saved · 0%")

        // Save £500 a month -> 12 months.
        replaceAfterReveal(app, field: app.textFields["savingsMonthlyField"], with: "500")
        dismissKeyboard(app)
        waitUntil(app.staticTexts["savingsMonthsLabel"], hasLabel: "12 months to go")
        waitUntil(app.staticTexts["savingsDateLabel"], labelBeginsWith: "Saving £500 a month for Holiday · by ")
        XCTAssertEqual(app.staticTexts["savingsYearlyHint"].label, "Want it in 1 year? Save £500 a month.")

        // £1,000 already saved -> £5,000 to go -> 10 months; a year would need £416.67 a month.
        replaceAfterReveal(app, field: app.textFields["savingsSavedField"], with: "1000")
        dismissKeyboard(app)
        waitUntil(app.staticTexts["savingsMonthsLabel"], hasLabel: "10 months to go")
        XCTAssertEqual(app.staticTexts["savingsProgressLabel"].label, "£1,000 of £6,000 saved · 16.7%")
        XCTAssertEqual(app.staticTexts["savingsRemainingLabel"].label, "£5,000 to go")
        XCTAssertEqual(app.staticTexts["savingsYearlyHint"].label, "Want it in 1 year? Save £416.67 a month.")

        // Quit and reopen: the goal and its amounts are still there.
        app.terminate()
        app.launchArguments = []
        app.launch()

        XCTAssertTrue(app.staticTexts["savingsAmount"].waitForExistence(timeout: 15))
        openTab(app, "Savings")
        waitUntil(app.staticTexts["savingsMonthsLabel"], hasLabel: "10 months to go")
        XCTAssertEqual(app.textFields["savingsGoalNameField"].value as? String, "Holiday")
        XCTAssertEqual(app.textFields["savingsSavedField"].value as? String, "1000")
        XCTAssertEqual(app.staticTexts["savingsProgressLabel"].label, "£1,000 of £6,000 saved · 16.7%")
    }

    // MARK: - Borrowing

    /// Mortgage, then car finance, with the monthly payment, interest, total and LTV checked.
    func testMortgageAndCarFinanceCalculators() throws {
        let app = launchFresh()
        openTab(app, "Tools")
        app.buttons["tool-borrowing"].tap()

        // Mortgage: £300,000 price, £30,000 deposit, 5% for 25 years.
        XCTAssertEqual(app.staticTexts["mortgageMonthly"].label, "—")
        type(app, app.textFields["mortgagePriceField"], "300000")
        type(app, app.textFields["mortgageDepositField"], "30000")
        type(app, app.textFields["mortgageRateField"], "5")
        dismissKeyboard(app)

        waitUntil(app.staticTexts["mortgageMonthly"], hasLabel: "£1,578.39")
        XCTAssertEqual(app.staticTexts["mortgageLoan"].label, "£270,000")
        XCTAssertEqual(app.staticTexts["mortgageInterest"].label, "£203,517.93")
        XCTAssertEqual(app.staticTexts["mortgageTotal"].label, "£503,517.93")
        XCTAssertEqual(app.staticTexts["mortgageLTV"].label, "90%")

        // 30 years instead: £1,449.42 a month, £251,790.62 interest.
        reveal(app, app.buttons["mortgageTerm-30"])
        app.buttons["mortgageTerm-30"].tap()
        waitUntil(app.staticTexts["mortgageMonthly"], hasLabel: "£1,449.42")
        XCTAssertEqual(app.staticTexts["mortgageInterest"].label, "£251,790.62")
        XCTAssertEqual(app.staticTexts["mortgageTotal"].label, "£551,790.62")

        // Car finance: £20,000 car, £2,000 deposit, 8% APR over 36 months.
        app.buttons["borrowMode-car"].tap()
        type(app, app.textFields["carPriceField"], "20000")
        type(app, app.textFields["carDepositField"], "2000")
        type(app, app.textFields["carRateField"], "8")
        reveal(app, app.buttons["carTerm-36"])
        app.buttons["carTerm-36"].tap()
        dismissKeyboard(app)

        waitUntil(app.staticTexts["carMonthly"], hasLabel: "£564.05")
        XCTAssertEqual(app.staticTexts["carLoan"].label, "£18,000")
        XCTAssertEqual(app.staticTexts["carInterest"].label, "£2,305.96")
        XCTAssertEqual(app.staticTexts["carTotal"].label, "£22,305.96")

        // 48 months instead: £439.43 a month, £3,092.76 interest.
        reveal(app, app.buttons["carTerm-48"])
        app.buttons["carTerm-48"].tap()
        waitUntil(app.staticTexts["carMonthly"], hasLabel: "£439.43")
        XCTAssertEqual(app.staticTexts["carInterest"].label, "£3,092.76")
        XCTAssertEqual(app.staticTexts["carTotal"].label, "£23,092.76")
    }

    // MARK: - Boost

    /// 50/30/20 from the real budget, and the what-if-I-cut-this calculator.
    func testBoostRuleAndWhatIfCut() throws {
        let app = launchFresh()

        setIncome(app, "3000")
        addExpense(app, name: "Rent", amount: "1200")
        addExpense(app, name: "Food", amount: "350") // outflows 1,550, surplus 1,450

        openTab(app, "Tools")
        app.buttons["tool-boost"].tap()

        XCTAssertTrue(app.staticTexts["ruleNeeds"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["ruleNeeds"].label, "£1,500")
        XCTAssertEqual(app.staticTexts["ruleWants"].label, "£900")
        XCTAssertEqual(app.staticTexts["ruleSave"].label, "£600")
        XCTAssertEqual(
            app.staticTexts["ruleVerdict"].label,
            "You're left with £1,450 a month (48.3%). That beats the 20% savings guide."
        )

        // Default cut: £50 off the first expense (Rent) -> £1,500 left, £600 a year.
        XCTAssertEqual(app.staticTexts["whatIfNewSavings"].label, "£1,500")
        XCTAssertEqual(app.staticTexts["whatIfYearly"].label, "That's £600 more a year.")

        // Cut Food by £100 -> £1,550 left, £1,200 a year, 51.7% of income.
        app.buttons["whatIfExpense-Food"].tap()
        replaceAfterReveal(app, field: app.textFields["whatIfAmountField"], with: "100")
        dismissKeyboard(app)
        waitUntil(app.staticTexts["whatIfNewSavings"], hasLabel: "£1,550")
        XCTAssertEqual(app.staticTexts["whatIfYearly"].label, "That's £1,200 more a year.")
        XCTAssertEqual(app.staticTexts["whatIfPercent"].label, "51.7% of your income, instead of 48.3%.")
    }

    // MARK: - Profiles

    /// Two profiles keep their own figures, switching swaps them, and relaunching opens the
    /// Select profile picker that enters the last-used (or chosen) profile with its data.
    func testProfilesKeepSeparateDataAndSwitch() throws {
        let app = launchFresh()

        // The default profile: income 3000, rent 1200 -> 1,800 left.
        setIncome(app, "3000")
        addExpense(app, name: "Rent", amount: "1200")
        let savings = app.staticTexts["savingsAmount"]
        waitUntil(savings, hasLabel: "£1,800")

        // Settings shows the one profile; deleting the only one is off.
        openTab(app, "Settings")
        XCTAssertTrue(app.staticTexts["profileCount"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["profileCount"].label, "1 of 5")
        XCTAssertTrue(app.buttons["profileRow-Me"].exists)
        XCTAssertFalse(app.buttons["deleteProfile-Me"].isEnabled)

        // Add a second profile (Sam): it starts empty and the app moves to it, on Home.
        app.buttons["addProfileButton"].tap()
        let nameField = app.textFields["profileNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        focus(app, nameField)
        typeSlowly(nameField, "Sam")
        app.buttons["profileAvatar-2"].tap()
        app.buttons["profileColor-3"].tap()
        app.buttons["saveProfileButton"].tap()

        XCTAssertTrue(savings.waitForExistence(timeout: 10))
        waitUntil(savings, hasLabel: "£0")

        // Sam's own numbers: income 2000, food 500 -> 1,500 left.
        setIncome(app, "2000")
        addExpense(app, name: "Food", amount: "500")
        waitUntil(savings, hasLabel: "£1,500")

        // Switch back to Me from Settings: the original numbers are intact.
        openTab(app, "Settings")
        XCTAssertTrue(app.staticTexts["profileCount"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["profileCount"].label, "2 of 5")
        XCTAssertTrue(app.buttons["profileRow-Sam"].exists)
        app.buttons["profileRow-Me"].tap()

        XCTAssertTrue(savings.waitForExistence(timeout: 10))
        waitUntil(savings, hasLabel: "£1,800")
        XCTAssertEqual(app.textFields["incomeField"].value as? String, "3000")
        XCTAssertTrue(app.buttons["expenseRow-Rent"].exists)
        XCTAssertFalse(app.buttons["expenseRow-Food"].exists)

        // Quit and reopen: the picker lists both profiles and remembers the last one used.
        app.terminate()
        app.launchArguments = []
        app.launch()

        XCTAssertTrue(app.staticTexts["selectProfileTitle"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["profileChoice-Me"].exists)
        XCTAssertTrue(app.buttons["profileChoice-Sam"].exists)
        XCTAssertTrue(app.staticTexts["LAST USED"].exists)

        // Enter Sam: Sam's figures, not Me's.
        app.buttons["profileChoice-Sam"].tap()
        XCTAssertTrue(savings.waitForExistence(timeout: 10))
        waitUntil(savings, hasLabel: "£1,500")
        XCTAssertEqual(app.textFields["incomeField"].value as? String, "2000")
        XCTAssertTrue(app.buttons["expenseRow-Food"].exists)
        XCTAssertFalse(app.buttons["expenseRow-Rent"].exists)
    }

    /// Stops at five profiles, renames one, deletes down to the last one and cannot delete that.
    func testProfileLimitRenameAndDelete() throws {
        let app = launchFresh()
        openTab(app, "Settings")
        XCTAssertTrue(app.staticTexts["profileCount"].waitForExistence(timeout: 5))

        // Add four more profiles: five in total.
        for name in ["Alex", "Bea", "Cal", "Dee"] {
            let add = app.buttons["addProfileButton"]
            reveal(app, add)
            add.tap()
            let field = app.textFields["profileNameField"]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            focus(app, field)
            typeSlowly(field, name)
            app.buttons["saveProfileButton"].tap()
            XCTAssertTrue(app.staticTexts["savingsAmount"].waitForExistence(timeout: 10))
            openTab(app, "Settings")
            XCTAssertTrue(app.staticTexts["profileCount"].waitForExistence(timeout: 5))
        }

        // Five is the limit.
        XCTAssertEqual(app.staticTexts["profileCount"].label, "5 of 5")
        XCTAssertTrue(app.staticTexts["profileLimitNote"].exists)
        XCTAssertFalse(app.buttons["addProfileButton"].exists)

        // Rename Bea to "Bea B" through her edit sheet.
        let edit = app.buttons["editProfile-Bea"]
        reveal(app, edit)
        edit.tap()
        let nameField = app.textFields["profileNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        replaceText(app, nameField, with: "Bea B")
        app.buttons["saveProfileButton"].tap()
        XCTAssertTrue(app.buttons["profileRow-Bea B"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["profileCount"].label, "5 of 5")

        // Delete a non-active profile: the count drops and Add profile comes back.
        deleteProfile(app, "Alex")
        waitUntil(app.staticTexts["profileCount"], hasLabel: "4 of 5")
        XCTAssertFalse(app.buttons["profileRow-Alex"].exists)
        XCTAssertTrue(app.buttons["addProfileButton"].waitForExistence(timeout: 5))

        // Delete down to the last one (Dee is active, so deleting her lands on Home).
        deleteProfile(app, "Bea B")
        waitUntil(app.staticTexts["profileCount"], hasLabel: "3 of 5")
        deleteProfile(app, "Cal")
        waitUntil(app.staticTexts["profileCount"], hasLabel: "2 of 5")
        deleteProfile(app, "Dee")
        XCTAssertTrue(app.staticTexts["savingsAmount"].waitForExistence(timeout: 10))

        // One profile left: it cannot be deleted.
        openTab(app, "Settings")
        XCTAssertTrue(app.staticTexts["profileCount"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["profileCount"].label, "1 of 5")
        XCTAssertTrue(app.buttons["profileRow-Me"].exists)
        XCTAssertFalse(app.buttons["deleteProfile-Me"].isEnabled)
        XCTAssertTrue(app.staticTexts["You can't delete your only profile."].exists)
    }

    // MARK: - Screenshots for the README

    /// Seeds a realistic budget, then saves a screenshot of every tab as an attachment.
    func testScreenshotsOfEveryTab() throws {
        let app = launchFresh()

        setIncome(app, "3000")
        addExpense(app, name: "Rent", amount: "1200")
        addExpense(app, name: "Food", amount: "350")
        addExpense(app, name: "Transport", amount: "120")
        app.swipeDown()
        attach(app, "01-home")

        // Debts.
        openTab(app, "Debts")
        addDebt(app, name: "Credit card", balance: "1200", apr: "24.9", minimum: "25")
        addDebt(app, name: "Car loan", balance: "5000", apr: "6.9", minimum: "100")
        reveal(app, app.textFields["debtPaymentField"])
        replaceText(app, app.textFields["debtPaymentField"], with: "300")
        dismissKeyboard(app)
        reveal(app, app.staticTexts["debtPlanMonths"])
        attach(app, "02-debts")

        // Savings.
        openTab(app, "Savings")
        type(app, app.textFields["savingsGoalNameField"], "Holiday")
        replaceAfterReveal(app, field: app.textFields["savingsTargetField"], with: "2500")
        replaceAfterReveal(app, field: app.textFields["savingsSavedField"], with: "400")
        replaceAfterReveal(app, field: app.textFields["savingsMonthlyField"], with: "200")
        dismissKeyboard(app)
        reveal(app, app.staticTexts["savingsMonthsLabel"])
        attach(app, "03-savings")

        // Borrowing: mortgage, then car finance (Tools tab, Borrowing tool).
        openTab(app, "Tools")
        app.buttons["tool-borrowing"].tap()
        type(app, app.textFields["mortgagePriceField"], "300000")
        type(app, app.textFields["mortgageDepositField"], "30000")
        type(app, app.textFields["mortgageRateField"], "4.5")
        dismissKeyboard(app)
        reveal(app, app.staticTexts["mortgageMonthly"])
        attach(app, "04-borrowing-mortgage")

        app.buttons["borrowMode-car"].tap()
        type(app, app.textFields["carPriceField"], "18000")
        type(app, app.textFields["carDepositField"], "2000")
        type(app, app.textFields["carRateField"], "7.9")
        dismissKeyboard(app)
        reveal(app, app.staticTexts["carMonthly"])
        attach(app, "05-borrowing-car")

        // Boost (same Tools tab, Boost tool).
        app.buttons["tool-boost"].tap()
        XCTAssertTrue(app.staticTexts["ruleNeeds"].waitForExistence(timeout: 5))
        app.buttons["whatIfExpense-Food"].tap()
        attach(app, "06-boost")

        // Settings with a second profile, and the Select profile picker on relaunch.
        openTab(app, "Settings")
        app.buttons["addProfileButton"].tap()
        let nameField = app.textFields["profileNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        focus(app, nameField)
        typeSlowly(nameField, "Sam")
        app.buttons["saveProfileButton"].tap()
        XCTAssertTrue(app.staticTexts["savingsAmount"].waitForExistence(timeout: 10))
        openTab(app, "Settings")
        XCTAssertTrue(app.staticTexts["profileCount"].waitForExistence(timeout: 5))
        attach(app, "07-settings")

        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.staticTexts["selectProfileTitle"].waitForExistence(timeout: 15))
        attach(app, "08-profile-picker")
    }

    // MARK: - Helpers

    private func launchFresh() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-reset-money"]
        app.launch()
        return app
    }

    private func openTab(_ app: XCUIApplication, _ name: String) {
        let tabButton = app.tabBars.buttons[name]
        if tabButton.waitForExistence(timeout: 4) {
            tabButton.tap()
            return
        }
        let button = app.buttons[name].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 4), "Tab \(name) should exist")
        button.tap()
    }

    private func setIncome(_ app: XCUIApplication, _ amount: String) {
        let income = app.textFields["incomeField"]
        XCTAssertTrue(income.waitForExistence(timeout: 15))
        focus(app, income)
        typeSlowly(income, amount)
        dismissKeyboard(app)
    }

    private func addExpense(_ app: XCUIApplication, name: String, amount: String) {
        let addButton = app.buttons["addExpenseButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        if !addButton.isHittable { app.swipeUp() }
        addButton.tap()

        let nameField = app.textFields["expenseNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        focus(app, nameField)
        typeSlowly(nameField, name)

        let amountField = app.textFields["expenseAmountField"]
        focus(app, amountField)
        typeSlowly(amountField, amount)

        app.buttons["saveExpenseButton"].tap()
    }

    private func addDebt(_ app: XCUIApplication, name: String, balance: String, apr: String, minimum: String) {
        let addButton = app.buttons["addDebtButton"]
        reveal(app, addButton)
        addButton.tap()

        let nameField = app.textFields["debtNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        focus(app, nameField)
        typeSlowly(nameField, name)

        type(app, app.textFields["debtBalanceField"], balance)
        type(app, app.textFields["debtAPRField"], apr)
        type(app, app.textFields["debtMinField"], minimum)

        app.buttons["saveDebtButton"].tap()
        XCTAssertFalse(app.textFields["debtNameField"].waitForExistence(timeout: 2), "The debt sheet should close after saving")
    }

    /// Taps a profile's bin, then confirms in the dialog that appears.
    private func deleteProfile(_ app: XCUIApplication, _ name: String) {
        let bin = app.buttons["deleteProfile-\(name)"]
        reveal(app, bin)
        bin.tap()
        let confirm = app.buttons["Delete profile"]
        if confirm.waitForExistence(timeout: 3) {
            confirm.tap()
            return
        }
        let sheetConfirm = app.sheets.buttons["Delete profile"]
        XCTAssertTrue(sheetConfirm.waitForExistence(timeout: 3), "The delete confirmation should appear")
        sheetConfirm.tap()
    }

    private func type(_ app: XCUIApplication, _ field: XCUIElement, _ text: String) {
        reveal(app, field)
        focus(app, field)
        typeSlowly(field, text)
    }

    /// Taps a field and waits for the keyboard to be fully up before typing.
    private func focus(_ app: XCUIApplication, _ field: XCUIElement) {
        field.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 4)
        usleep(400_000)
    }

    /// Types a character at a time so the app's state updates keep up (the decimal pad sends
    /// the whole string in one burst otherwise, and fast bursts can get dropped).
    private func typeSlowly(_ field: XCUIElement, _ text: String) {
        for character in text {
            field.typeText(String(character))
            usleep(120_000)
        }
        usleep(200_000)
    }

    private func replaceText(_ field: XCUIElement, with text: String) {
        replaceText(XCUIApplication(), field, with: text)
    }

    private func replaceText(_ app: XCUIApplication, _ field: XCUIElement, with text: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        focus(app, field)
        let existing = (field.value as? String) ?? ""
        if !existing.isEmpty {
            for _ in 0..<existing.count {
                field.typeText(XCUIKeyboardKey.delete.rawValue)
                usleep(120_000)
            }
            usleep(250_000)
        }
        typeSlowly(field, text)
    }

    /// Scrolls until the field is on screen, then replaces its text.
    private func replaceAfterReveal(_ app: XCUIApplication, field: XCUIElement, with text: String) {
        reveal(app, field)
        replaceText(app, field, with: text)
    }

    /// Taps the keyboard's Done button when the keyboard is up.
    private func dismissKeyboard(_ app: XCUIApplication) {
        let done = app.buttons["keyboardDone"]
        if done.exists && done.isHittable { done.tap() }
    }

    /// Scrolls the screen until `element` can be tapped.
    private func reveal(_ app: XCUIApplication, _ element: XCUIElement, maxSwipes: Int = 8) {
        if !element.isHittable {
            dismissKeyboard(app)
        }
        if !element.waitForExistence(timeout: 3) {
            for _ in 0..<5 where !element.exists {
                app.swipeUp(velocity: .slow)
            }
            XCTAssertTrue(element.waitForExistence(timeout: 3), "Element should exist: \(element)")
        }
        let screen = app.windows.firstMatch.frame
        var swipes = 0
        while !element.isHittable && swipes < maxSwipes {
            if element.frame.midY > screen.midY {
                app.swipeUp(velocity: .slow)
            } else {
                app.swipeDown(velocity: .slow)
            }
            swipes += 1
        }
        XCTAssertTrue(element.isHittable, "Element should be on screen: \(element)")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        usleep(700_000)
        // Scroll the page back to the top so the header and headline are in the picture.
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        usleep(600_000)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitUntil(_ element: XCUIElement, hasLabel label: String, timeout: TimeInterval = 10) {
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Expected \(label), saw \(element.label)")
    }

    private func waitUntil(_ element: XCUIElement, labelBeginsWith prefix: String, timeout: TimeInterval = 10) {
        let predicate = NSPredicate(format: "label BEGINSWITH %@", prefix)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Expected a label beginning \(prefix), saw \(element.label)")
    }
}
