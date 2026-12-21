import XCTest
@testable import Game6561

final class GamePreferencesTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!
    private var prefs: GamePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "game6561.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
        prefs = GamePreferences(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        prefs = nil
        defaults = nil
        super.tearDown()
    }

    func testSoundDefaultsToEnabled() {
        XCTAssertTrue(prefs.isSoundEnabled)
        prefs.isSoundEnabled = false
        XCTAssertFalse(prefs.isSoundEnabled)
    }

    func testThemeAndTutorialRoundTrip() {
        XCTAssertFalse(prefs.isDarkTheme)
        prefs.isDarkTheme = true
        XCTAssertTrue(prefs.isDarkTheme)

        XCTAssertFalse(prefs.hasSeenTutorial)
        prefs.hasSeenTutorial = true
        XCTAssertTrue(prefs.hasSeenTutorial)
        prefs.resetTutorial()
        XCTAssertFalse(prefs.hasSeenTutorial)
    }

    func testSaveLoadAndClearGameState() {
        var grid = Array(repeating: Array(repeating: 0, count: gridSize), count: gridSize)
        grid[0][0] = 1
        grid[2][3] = 4
        let state = GameState(
            grid: grid,
            score: 120,
            best: 200,
            moves: 7,
            gameTimer: 33,
            gameWon: false,
            gameOver: false,
            combo: 2,
            totalMerges: 5,
            maxCombo: 3
        )

        prefs.saveGameState(state)
        let loaded = prefs.loadGameState()
        XCTAssertEqual(loaded?.grid[0][0], 1)
        XCTAssertEqual(loaded?.grid[2][3], 4)
        XCTAssertEqual(loaded?.score, 120)
        XCTAssertEqual(loaded?.best, 200)
        XCTAssertEqual(loaded?.moves, 7)
        XCTAssertEqual(loaded?.gameTimer, 33)
        XCTAssertEqual(loaded?.combo, 2)
        XCTAssertEqual(loaded?.totalMerges, 5)
        XCTAssertEqual(loaded?.maxCombo, 3)

        prefs.clearGameState()
        XCTAssertNil(prefs.loadGameState())
    }

    func testRecordGameUpdatesStatistics() {
        let stats = prefs.recordGame(won: true, finalScore: 80, finalMoves: 12, finalMaxCombo: 4)
        XCTAssertEqual(stats.gamesPlayed, 1)
        XCTAssertEqual(stats.gamesWon, 1)
        XCTAssertEqual(stats.bestScore, 80)
        XCTAssertEqual(stats.totalMoves, 12)
        XCTAssertEqual(stats.maxCombo, 4)
        XCTAssertEqual(prefs.statistics.gamesPlayed, 1)
    }

    func testUpdateBestScoreKeepsHighestValue() {
        prefs.updateBestScore(40)
        XCTAssertEqual(prefs.statistics.bestScore, 40)
        prefs.updateBestScore(12)
        XCTAssertEqual(prefs.statistics.bestScore, 40)
    }

    func testWAVHeaderIsWellFormed() {
        let data = SoundManager.makeWAV(frequency: 440, duration: 0.05, volume: 0.1, waveform: .sine)
        XCTAssertGreaterThan(data.count, 44)
        XCTAssertEqual(String(data: data.prefix(4), encoding: .ascii), "RIFF")
        XCTAssertEqual(String(data: data.subdata(in: 8..<12), encoding: .ascii), "WAVE")
    }
}
