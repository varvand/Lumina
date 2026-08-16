import Testing
@testable import SwiftLibrary

struct DesignComponentTests {
    @Test("Library entries are uniquely identified and numbered in order")
    func libraryIsWellFormed() {
        let library = DesignComponent.library

        #expect(library.count == 5)
        #expect(Set(library.map(\.id)).count == library.count)
        #expect(library.map(\.index) == Array(1...library.count))
        #expect(library.allSatisfy { !$0.title.isEmpty && !$0.hint.isEmpty })
    }
}
