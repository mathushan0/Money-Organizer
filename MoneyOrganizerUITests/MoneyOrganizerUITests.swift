import XCTest

final class MoneyOrganizerUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Enters income, adds expenses, edits them, deletes one, and checks the data survives a relaunch.
    func testIncomeExpensesEditDeleteAndPersistence() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-reset-budget"]
        app.launch()

        let savings = app.staticTexts["savingsAmount"]
        XCTAssertTrue(savings.waitForExistence(timeout: 15), "The summary card should show on launch")
        XCTAssertEqual(savings.label, "£0")

        // Monthly take-home income.
        let income = app.textFields["incomeField"]
        income.tap()
        income.typeText("3000")
        app.buttons["keyboardDone"].tap()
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
        replaceText(app.textFields["expenseAmountField"], with: "400")
        app.buttons["saveExpenseButton"].tap()
        waitUntil(savings, hasLabel: "£1,280") // 3,000 - 1,720
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "42.7% of your income")

        // Edit a name: Rent -> Rent & bills.
        app.buttons["expenseRow-Rent"].tap()
        replaceText(app.textFields["expenseNameField"], with: "Rent & bills")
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
        let app = XCUIApplication()
        app.launchArguments = ["-reset-budget"]
        app.launch()

        let savings = app.staticTexts["savingsAmount"]
        XCTAssertTrue(savings.waitForExistence(timeout: 15))

        let income = app.textFields["incomeField"]
        income.tap()
        income.typeText("1000")
        app.buttons["keyboardDone"].tap()

        addExpense(app, name: "Rent", amount: "1500")
        waitUntil(savings, hasLabel: "-£500")
        XCTAssertEqual(app.staticTexts["savingsPercent"].label, "-50% of your income")
        XCTAssertTrue(app.staticTexts["Over budget each month"].exists)
    }

    /// Swiping left on a row deletes it.
    func testSwipeLeftToDelete() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-reset-budget"]
        app.launch()

        let savings = app.staticTexts["savingsAmount"]
        XCTAssertTrue(savings.waitForExistence(timeout: 15))

        let income = app.textFields["incomeField"]
        income.tap()
        income.typeText("500")
        app.buttons["keyboardDone"].tap()

        addExpense(app, name: "Food", amount: "200")
        waitUntil(savings, hasLabel: "£300")

        app.buttons["expenseRow-Food"].swipeLeft()
        let deleteButton = app.buttons["Delete"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5))
        deleteButton.tap()

        waitUntil(savings, hasLabel: "£500")
        XCTAssertFalse(app.buttons["expenseRow-Food"].exists)
    }

    // MARK: - Helpers

    private func addExpense(_ app: XCUIApplication, name: String, amount: String) {
        let addButton = app.buttons["addExpenseButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        if !addButton.isHittable { app.swipeUp() }
        addButton.tap()

        let nameField = app.textFields["expenseNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText(name)

        let amountField = app.textFields["expenseAmountField"]
        amountField.tap()
        amountField.typeText(amount)

        app.buttons["saveExpenseButton"].tap()
    }

    private func replaceText(_ field: XCUIElement, with text: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        let existing = (field.value as? String) ?? ""
        if !existing.isEmpty {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        field.typeText(text)
    }

    private func waitUntil(_ element: XCUIElement, hasLabel label: String, timeout: TimeInterval = 10) {
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Expected \(label), saw \(element.label)")
    }
}
