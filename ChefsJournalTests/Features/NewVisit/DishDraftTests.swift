import Testing
@testable import ChefsJournal

struct DishDraftTests {
    @Test func blankNameIsIncomplete() {
        #expect(!DishDraft(name: "   ", tasteScore: 7, priceScore: 9, quantityScore: 9).isComplete)
    }

    @Test func nameAndAllThreeScoresIsComplete() {
        #expect(DishDraft(name: "California Roll", tasteScore: 7, priceScore: 9, quantityScore: 6).isComplete)
    }

    @Test func missingQuantityIsIncomplete() {
        #expect(!DishDraft(name: "California Roll", tasteScore: 7, priceScore: 9).isComplete)
    }

    @Test func quantityAloneCountsAsContent() {
        #expect(DishDraft(quantityScore: 6).hasContent)
    }
}
