import XCTest
@testable import Game6561

final class GameEngineTests: XCTestCase {

    private func emptyGrid() -> [[Int]] {
        Array(repeating: Array(repeating: 0, count: gridSize), count: gridSize)
    }

    private func state(grid: [[Int]], score: Int = 0, moves: Int = 0, combo: Int = 0) -> GameState {
        GameState(grid: grid, score: score, moves: moves, combo: combo)
    }

    private func tileCount(_ grid: [[Int]]) -> Int {
        grid.flatMap { $0 }.filter { $0 != 0 }.count
    }

    func testTileValuesAndWinIndex() {
        XCTAssertEqual(tileValues, [0, 3, 9, 27, 81, 243, 729, 2187, 6561])
        XCTAssertEqual(tileValues[winTileExp], 6561)
        XCTAssertEqual(maxTileExp, 8)
        XCTAssertEqual(gridSize, 6)
    }

    func testInitialStatePlacesTwoTiles() {
        let initial = GameEngine.createInitialState()
        XCTAssertEqual(tileCount(initial.grid), 2)
        XCTAssertEqual(initial.score, 0)
        XCTAssertEqual(initial.moves, 0)
        XCTAssertFalse(initial.gameWon)
        XCTAssertFalse(initial.gameOver)
        for row in initial.grid {
            for exp in row where exp != 0 {
                XCTAssertEqual(exp, 1, "New tiles should be exponent 1 (value 3)")
            }
        }
    }

    func testThreeIdenticalTilesMergeLeft() {
        var grid = emptyGrid()
        grid[0] = [1, 1, 1, 0, 0, 0]
        let next = GameEngine.move(state(grid: grid), direction: .left)

        XCTAssertEqual(next.grid[0][0], 2)
        XCTAssertEqual(next.score, 9)
        XCTAssertEqual(next.moves, 1)
        XCTAssertEqual(next.combo, 1)
        XCTAssertEqual(next.totalMerges, 1)
        XCTAssertEqual(tileCount(next.grid), 2) // merged 9 plus one spawn
    }

    func testTwoIdenticalTilesDoNotMerge() {
        var grid = emptyGrid()
        grid[0] = [1, 1, 0, 0, 0, 0]
        let next = GameEngine.move(state(grid: grid), direction: .left)

        XCTAssertEqual(next.grid[0][0], 1)
        XCTAssertEqual(next.grid[0][1], 1)
        XCTAssertEqual(next.score, 0)
        XCTAssertEqual(next.moves, 0)
        XCTAssertEqual(next.history.count, 0)
    }

    func testMergeRightUpAndDown() {
        var rightGrid = emptyGrid()
        rightGrid[0] = [0, 0, 0, 1, 1, 1]
        let right = GameEngine.move(state(grid: rightGrid), direction: .right)
        XCTAssertEqual(right.grid[0][5], 2)
        XCTAssertEqual(right.score, 9)

        var upGrid = emptyGrid()
        upGrid[0][0] = 1
        upGrid[1][0] = 1
        upGrid[2][0] = 1
        let up = GameEngine.move(state(grid: upGrid), direction: .up)
        XCTAssertEqual(up.grid[0][0], 2)

        var downGrid = emptyGrid()
        downGrid[3][0] = 1
        downGrid[4][0] = 1
        downGrid[5][0] = 1
        let down = GameEngine.move(state(grid: downGrid), direction: .down)
        XCTAssertEqual(down.grid[5][0], 2)
    }

    func testFiveIdenticalTilesMergeThreeAndLeaveTwo() {
        var grid = emptyGrid()
        grid[0] = [1, 1, 1, 1, 1, 0]
        let next = GameEngine.move(state(grid: grid), direction: .left)
        XCTAssertEqual(next.grid[0][0], 2)
        XCTAssertEqual(next.grid[0][1], 1)
        XCTAssertEqual(next.grid[0][2], 1)
        XCTAssertEqual(next.score, 9)
    }

    func testComboBonusOnConsecutiveMerges() {
        var firstGrid = emptyGrid()
        firstGrid[0] = [1, 1, 1, 0, 0, 0]
        let first = GameEngine.move(state(grid: firstGrid), direction: .left)
        XCTAssertEqual(first.combo, 1)
        XCTAssertEqual(first.score, 9)

        var secondGrid = emptyGrid()
        secondGrid[1] = [2, 2, 2, 0, 0, 0]
        var primed = first
        primed.grid = secondGrid
        let second = GameEngine.move(primed, direction: .left)
        XCTAssertEqual(second.combo, 2)
        // Second merge scores 27 plus 10% combo bonus: 27 + Int(27 * 0.1 * 1) = 29
        XCTAssertEqual(second.score, first.score + 29)
        XCTAssertEqual(second.maxCombo, 2)
    }

    func testComboResetsWhenMoveDoesNotMerge() {
        var grid = emptyGrid()
        grid[0] = [1, 0, 0, 0, 0, 2]
        let moved = GameEngine.move(state(grid: grid, combo: 3), direction: .left)
        XCTAssertEqual(moved.combo, 0)
        XCTAssertEqual(moved.score, 0)
        XCTAssertEqual(moved.moves, 1)
    }

    func testThree2187TilesMergeInto6561AndWin() {
        var grid = emptyGrid()
        grid[0] = [7, 7, 7, 0, 0, 0]
        let next = GameEngine.move(state(grid: grid), direction: .left)
        XCTAssertEqual(next.grid[0][0], 8)
        XCTAssertEqual(next.score, 6561)
        XCTAssertTrue(next.gameWon)
    }

    func testMaxLevelTilesDoNotMergeFurther() {
        var grid = emptyGrid()
        grid[0] = [8, 8, 8, 0, 0, 0]
        let next = GameEngine.move(state(grid: grid), direction: .left)
        XCTAssertEqual(Array(next.grid[0].prefix(3)), [8, 8, 8])
        XCTAssertEqual(next.score, 0)
        XCTAssertEqual(next.moves, 0)
        XCTAssertFalse(next.gameWon)
    }

    func testUndoRestoresPreviousBoardScoreAndMoves() {
        var grid = emptyGrid()
        grid[0] = [1, 1, 1, 0, 0, 0]
        let moved = GameEngine.move(state(grid: grid, score: 10, moves: 4), direction: .left)
        let undone = GameEngine.undo(moved)

        XCTAssertNotNil(undone)
        XCTAssertEqual(undone?.grid[0], [1, 1, 1, 0, 0, 0])
        XCTAssertEqual(undone?.score, 10)
        XCTAssertEqual(undone?.moves, 4)
        XCTAssertEqual(undone?.history.count, 0)
    }

    func testUndoUnavailableWhenHistoryEmptyOrGameOver() {
        XCTAssertNil(GameEngine.undo(GameState()))

        var over = GameState()
        over.gameOver = true
        over.history = [HistoryEntry(grid: emptyGrid(), score: 0, moves: 0, gameWon: false, gameOver: false, combo: 0)]
        XCTAssertNil(GameEngine.undo(over))
    }

    func testHistoryIsCappedAtTenMoves() {
        var current = GameState()
        current.grid[0][0] = 1
        current.grid[5][5] = 2

        for _ in 0..<12 {
            let left = GameEngine.move(current, direction: .left)
            if left != current {
                current = left
            } else {
                current = GameEngine.move(current, direction: .right)
            }
            // Keep a spare empty cell so the board never locks.
            if !current.hasEmptyCell {
                current.grid[5][5] = 0
            }
        }

        XCTAssertLessThanOrEqual(current.history.count, maxHistory)
        XCTAssertEqual(current.history.count, maxHistory)
    }

    func testGameOverWhenBoardIsFullAndNoMergesRemain() {
        var locked = emptyGrid()
        for r in 0..<gridSize {
            for c in 0..<gridSize {
                locked[r][c] = ((r + c) % 2 == 0) ? 1 : 2
            }
        }

        XCTAssertFalse(locked.contains { $0.contains(0) })
        for direction in Direction.allCases {
            let moved = GameEngine.move(state(grid: locked), direction: direction)
            XCTAssertEqual(moved.grid, locked)
            XCTAssertEqual(moved.moves, 0)
        }

        // One empty cell: sliding right fills it, the spawn occupies the last hole,
        // and a 1/2 checkerboard still has no three-tile merges.
        var almostFull = locked
        almostFull[0][5] = 0
        almostFull[0][4] = 1
        let finished = GameEngine.move(state(grid: almostFull), direction: .right)
        XCTAssertEqual(finished.moves, 1)
        XCTAssertFalse(finished.hasEmptyCell)
        XCTAssertTrue(finished.gameOver)
    }

    func testMoveIgnoredAfterWinUntilStateClearsWinFlag() {
        var grid = emptyGrid()
        grid[0] = [1, 0, 0, 0, 0, 2]
        var won = state(grid: grid)
        won.gameWon = true
        let next = GameEngine.move(won, direction: .left)
        XCTAssertEqual(next.grid, grid)
        XCTAssertEqual(next.moves, 0)
    }

    func testFormatTime() {
        XCTAssertEqual(formatTime(0), "00:00")
        XCTAssertEqual(formatTime(75), "01:15")
        XCTAssertEqual(formatTime(600), "10:00")
    }
}
