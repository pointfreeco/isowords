import AudioPlayerClient
import ComposableArchitecture
import Dispatch
import SelectionSoundsCore
import SharedModels

extension Reducer<Game.State, Game.Action> {
  func sounds() -> some Reducer<Game.State, Game.Action> {
    _GameSounds(base: self)
  }
}

private enum GameSoundsCancelID { case cubeShaking }

@Reducer
public struct _GameSounds<Base: Reducer<Game.State, Game.Action>> {
  @Dependency(\.audioPlayer) var audioPlayer
  @Dependency(\.date) var date
  @Dependency(\.dictionary.contains) var dictionaryContains
  @Dependency(\.mainQueue) var mainQueue

  let base: Base

  public var body: some Reducer<Game.State, Game.Action> {
    let audioPlayer = self.audioPlayer
    let mainQueue = self.mainQueue
    Reduce { state, action in
      switch action {
      case .submitButtonTapped, .wordSubmitButton(.delegate(.confirmSubmit)):
        state.isSubmittingWord = true
      default:
        break
      }
      return .none
    }
    self.core
      .onChange(of: { $0.destination.is(\.some.gameOver) }) { _, _ in
        .run { _ in
          Task.cancel(id: GameSoundsCancelID.cubeShaking)
          for music in AudioPlayerClient.Sound.allMusic where music != .gameOverMusicLoop {
            await audioPlayer.stop(music)
          }
        }
      }
      .onChange(of: \.secondsPlayed) { _, state in
        let secondsPlayed = state.secondsPlayed
        if secondsPlayed == state.gameMode.seconds - 10 {
          return .run { _ in await audioPlayer.play(.timed10SecWarning) }
        } else if secondsPlayed >= state.gameMode.seconds - 5
          && secondsPlayed <= state.gameMode.seconds
        {
          return .run { _ in await audioPlayer.play(.timedCountdownTone) }
        } else {
          return .none
        }
      }
      .onChange(of: \.selectedWord) { previousSelection, state in
        guard
          // Deselecting a word
          !previousSelection.isEmpty && state.selectedWord.isEmpty,
          // Previous selected word wasn't just played
          state.playedWords.last?.word != state.cubes.string(from: previousSelection)
        else { return .none }

        let sound: AudioPlayerClient.Sound = state.isSubmittingWord ? .invalidWord : .cubeDeselect
        return .run { _ in await audioPlayer.play(sound) }
      }
      .onChange(of: \.selectedWord) { previousSelection, state in
        let selectedWord = state.selectedWord
        guard !selectedWord.isEmpty
        else {
          state.cubeStartedShakingAt = nil
          return .cancel(id: GameSoundsCancelID.cubeShaking)
        }

        let previousWord = state.cubes.string(from: previousSelection)
        let previousWordIsValid =
          self.dictionaryContains(previousWord, state.language)
          && !state.hasBeenPlayed(word: previousWord)
        let cubeWasShaking =
          previousWordIsValid
          && previousSelection.contains { state.cubes[$0].useCount == 2 }
        let cubeIsShaking =
          state.selectedWordIsValid
          && selectedWord.contains { state.cubes[$0].useCount == 2 }

        if cubeIsShaking {
          state.cubeStartedShakingAt = state.cubeStartedShakingAt ?? self.date()

          return cubeWasShaking
            ? .none
            : .run { _ in
              await audioPlayer.play(.cubeShake)
              for await _ in mainQueue.timer(interval: .seconds(2)) {
                await audioPlayer.play(.cubeShake)
              }
            }
            .cancellable(id: GameSoundsCancelID.cubeShaking)

        } else {
          state.cubeStartedShakingAt = nil
          return .cancel(id: GameSoundsCancelID.cubeShaking)
        }
      }
      .onChange(of: \.moves.last) { _, state in
        guard
          let lastMove = state.moves.last,
          case let .playedWord(indexCubeFaces) = lastMove.type,
          let firstFace = indexCubeFaces.first,
          let firstAscii = state.cubes[firstFace.index][firstFace.side].letter.first?.utf8.first
        else { return .none }

        let firstIndex = Int(
          (firstAscii - .init(ascii: "A"))
            .quotientAndRemainder(dividingBy: .init(ascii: "O") - .init(ascii: "A"))
            .remainder
        )

        return .run { _ in
          await audioPlayer.play(AudioPlayerClient.Sound.allSubmits[firstIndex])
        }
      }
      .selectionSounds(
        contains: { [dictionaryContains = self.dictionaryContains] in dictionaryContains($1, $0.language) },
        hasBeenPlayed: { $0.hasBeenPlayed(word: $1) },
        puzzle: \.cubes,
        selectedWord: \.selectedWord
      )
    Reduce { state, _ in
      state.isSubmittingWord = false
      return .none
    }
  }

  @ReducerBuilder<Game.State, Game.Action>
  var core: some Reducer<Game.State, Game.Action> {
    let audioPlayer = self.audioPlayer
    self.base
    Reduce { state, action in
      switch action {
      case .task:
        return .run { [gameMode = state.gameMode, isDemo = state.isDemo] _ in
          if gameMode == .timed {
            await audioPlayer
              .play(
                isDemo
                  ? .timedGameBgLoop1
                  : [.timedGameBgLoop1, .timedGameBgLoop2].randomElement()!
              )

          } else {
            await audioPlayer
              .loop([.unlimitedGameBgLoop1, .unlimitedGameBgLoop2].randomElement()!)
          }
        }

      case .confirmRemoveCube:
        return .run { _ in await audioPlayer.play(.cubeRemove) }

      default:
        return .none
      }
    }
  }
}

extension Game.State {
  func hasBeenPlayed(word: String) -> Bool {
    self.moves.contains {
      $0.type.playedWord.map { self.cubes.string(from: $0) } == word
    }
  }
}
