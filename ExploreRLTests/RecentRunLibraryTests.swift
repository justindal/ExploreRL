import Foundation
import Testing

@testable import ExploreRL

@MainActor
struct RecentRunLibraryTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testLibrary_listsRunsApartFromSavedAgents() throws {
        let agent = try add("Parent", origin: .saved)
        let older = try add("Cart Pole", modifiedAt: 100)
        let newer = try add("Cart Pole", modifiedAt: 200, parentID: agent.id)
        let library = LibraryViewModel(storage: storage)
        library.loadSessions()

        #expect(library.sessions.map(\.id) == [agent.id])
        #expect(library.recentRuns.map(\.id) == [newer.id, older.id])
        #expect(library.parent(of: newer)?.id == agent.id)
        #expect(library.parent(of: older) == nil)
        #expect(library.filteredRecentRuns(matching: "no match").isEmpty)
    }

    @Test func testResetFilters_showsEveryAgentNewestFirst() throws {
        let agent = try add("Parent", origin: .saved)
        let library = LibraryViewModel(storage: storage)
        library.loadSessions()
        #expect(!library.hasCustomFilters)

        library.sortOrder = .nameAsc
        library.algorithmFilters = Set(AlgorithmFilter.allCases).filter {
            $0.rawValue != agent.algorithmType.rawValue
        }
        #expect(library.hasCustomFilters)
        #expect(library.sortedAndFilteredSessions(matching: "").isEmpty)

        library.resetFilters()
        #expect(!library.hasCustomFilters && library.sortOrder == .dateDesc)
        #expect(library.sortedAndFilteredSessions(matching: "").map(\.id) == [agent.id])
    }

    @Test func testKeep_movesTheRunToSavedAgents() throws {
        let run = try add("Cart Pole")
        let library = LibraryViewModel(storage: storage)
        library.loadSessions()
        library.keep(run, as: "  ")
        #expect(library.recentRunError != nil && library.sessions.isEmpty)
        library.keep(run, as: " Mine ")
        #expect(library.sessions.map(\.name) == ["Mine"] && library.sessions.map(\.id) == [run.id])
        #expect(library.recentRuns.isEmpty)
    }

    @Test func testUpdate_afterTheParentWasDeleted_reportsAndKeepsTheRun() throws {
        let agent = try add("Parent", origin: .saved)
        let run = try add("Cart Pole", parentID: agent.id)
        let library = LibraryViewModel(storage: storage)
        library.loadSessions()
        try storage.delete(sessionID: agent.id)

        #expect(!library.update(agent, from: run))
        #expect(library.recentRunError != nil)
        #expect(library.recentRuns.map(\.id) == [run.id] && library.parent(of: run) == nil)
    }

    @Test func testHome_offersOnlyTheLatestUnfinishedRun() throws {
        let agent = try add("Parent", origin: .saved)
        let home = HomeViewModel(storage: storage)
        home.loadSessions(specs: [])
        #expect(home.unfinishedRun(besides: nil) == nil)

        let run = try add("Cart Pole", modifiedAt: 100)
        home.loadSessions(specs: [])
        #expect(home.unfinishedRun(besides: nil)?.id == run.id)
        #expect(home.unfinishedRun(besides: run.environmentID) == nil)
        #expect(home.sessions.map(\.id) == [agent.id])

        try add("Cart Pole", modifiedAt: 200, steps: 50_000)
        home.loadSessions(specs: [])
        #expect(home.unfinishedRun(besides: nil) == nil)
    }

    @discardableResult
    private func add(
        _ name: String, origin: SessionOrigin = .autosaved, modifiedAt: Double = 0,
        parentID: UUID? = nil, steps: Int = 6_000
    ) throws -> SavedSession {
        var session = SessionStorageFixture.session(name: name)
        session.environmentVersion = EnvironmentVersion.current(for: session.environmentID)
        session.origin = origin
        session.modifiedAt = Date(timeIntervalSince1970: 1_797_000_000 + modifiedAt)
        session.parentID = parentID
        session.results.currentTimestep = steps
        try fixture.addAgent(session)
        return session
    }
}
