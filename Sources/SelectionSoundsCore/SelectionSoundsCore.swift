import AudioPlayerClient
import ComposableArchitecture
import SharedModels
import TcaHelpers

extension Reducer where State: Sendable {
  public func selectionSounds(
    contains: @escaping @Sendable (State, String) -> Bool,
    hasBeenPlayed: @escaping @Sendable (State, String) -> Bool,
    puzzle: @escaping @Sendable (State) -> Puzzle,
    selectedWord: @escaping @Sendable (State) -> [IndexedCubeFace]
  ) -> SelectionSounds<Self> {
    SelectionSounds(
      base: self,
      contains: contains,
      hasBeenPlayed: hasBeenPlayed,
      puzzle: puzzle,
      selectedWord: selectedWord
    )
  }
}

@Reducer
public struct SelectionSounds<Base: Reducer> where Base.State: Sendable {
  let base: Base
  let contains: @Sendable (Base.State, String) -> Bool
  let hasBeenPlayed: @Sendable (Base.State, String) -> Bool
  let puzzle: @Sendable (Base.State) -> Puzzle
  let selectedWord: @Sendable (Base.State) -> [IndexedCubeFace]

  @Dependency(\.audioPlayer.play) var playSound

  public var body: some ReducerOf<Base> {
    self.base.onChange(of: self.selectedWord) { previousSelection, state in
      let selection = self.selectedWord(state)
      return .run {
        [
          state, contains = self.contains, hasBeenPlayed = self.hasBeenPlayed,
          playSound = self.playSound, puzzle = self.puzzle
        ] _ in
        if let noteIndex = noteIndex(
          selectedWord: selection,
          cubes: puzzle(state),
          notes: AudioPlayerClient.Sound.allNotes
        ) {
          await playSound(AudioPlayerClient.Sound.allNotes[noteIndex])
        }

        let selectedWordString = puzzle(state).string(from: selection)
        if !hasBeenPlayed(state, selectedWordString)
          && contains(state, selectedWordString)
        {
          let validCount = selectedWordString
            .indices
            .dropFirst(2)
            .reduce(into: 0) { count, index in
              count +=
                contains(state, String(selectedWordString[...index]))
                ? 1
                : 0
            }
          if validCount > 0 {
            await playSound(.validWord(level: validCount))
          }
        }
      }
    }
  }
}

private func noteIndex(
  selectedWord: [IndexedCubeFace],
  cubes: Puzzle,
  notes: [AudioPlayerClient.Sound]
) -> Int? {
  guard
    let firstFace = selectedWord.first,
    let firstAscii = cubes[firstFace].letter.first?.utf8.first
  else { return nil }

  let firstIndex = Int(
    (firstAscii - .init(ascii: "A"))
      .quotientAndRemainder(dividingBy: .init(ascii: "O") - .init(ascii: "A"))
      .remainder
  )

  return min(
    firstIndex + selectedWord.count - 1,
    notes.count - 1
  )
}
