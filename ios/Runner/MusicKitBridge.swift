import MusicKit
import MediaPlayer
import AVFoundation
import Flutter
import Foundation

// MusicKitBridge — Flutter Method Channel for MusicKit integration.
//
// Channel name: com.remusic.music/musickit
//
// Methods:
//   requestAuthorization    → String (authorized|denied|restricted|notDetermined)
//   getAuthorizationStatus  → String
//   fetchLibrary            → [[String: Any?]] — paginated, all tracks
//   fetchDownloadedOnly     → [[String: Any?]] — MPMediaQuery, offline-safe
//   fetchArtwork            → Uint8List? — lazy artwork for a local media item
//   addToPlaylist           → Bool
//   playPreview             → void
//   stopPreview             → void
//   playLocal               → Bool — play a downloaded media-library item
//   stopLocal / pauseLocal / resumeLocal → void — app-scoped library player
//   playSong                → Bool — full song via the user's MusicKit account
//   stopSong / pauseSong / resumeSong → void — MusicKit application player
//
// iOS minimum deployment target: 15.0
// MusicLibraryRequest and playlist mutation require iOS 16+. On iOS 15 the full
// Apple Music library request reports IOS_VERSION; Spotify and the downloaded-
// only MPMediaQuery path remain available.
// MPMediaQuery for downloaded-only is available from iOS 4 — no version guard needed.

@available(iOS 15.0, *)
class MusicKitBridge: NSObject, FlutterPlugin {

  // MARK: - Registration

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.remusic.music/musickit",
      binaryMessenger: registrar.messenger()
    )
    let instance = MusicKitBridge()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  // MARK: - Private state

  private var previewPlayer: AVPlayer?
  private var libraryPlayer: MPMusicPlayerController?
  private enum ActiveEngine { case none, musicKit, local }
  private var activeEngine: ActiveEngine = .none

  // MARK: - Method dispatch

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {

    case "requestAuthorization":
      Task { await self.requestAuthorization(result: result) }

    case "getAuthorizationStatus":
      result(MusicAuthorization.currentStatus.flutterString)

    case "fetchLibrary":
      if #available(iOS 16.0, *) {
        self.startFetchLibrary(result: result)
      } else {
        result(FlutterError(
          code:    "IOS_VERSION",
          message: "Apple Music library sync requires iOS 16 or later. Spotify and downloaded-tracks sync still work.",
          details: nil
        ))
      }

    case "fetchLibraryPreview":
      if #available(iOS 16.0, *) {
        let args = call.arguments as? [String: Any]
        let limit = args?["limit"] as? Int ?? 100
        self.startFetchLibraryPreview(limit: limit, result: result)
      } else {
        result(FlutterError(
          code:    "IOS_VERSION",
          message: "Apple Music library sync requires iOS 16 or later.",
          details: nil
        ))
      }

    case "fetchDownloadedOnly":
      self.fetchDownloadedOnly(result: result)

    case "fetchArtwork":
      let args     = call.arguments as? [String: Any]
      let idString = args?["id"] as? String ?? "0"
      let id       = UInt64(idString) ?? 0
      let size     = args?["size"] as? Int ?? 600
      let title    = args?["title"] as? String
      let artist   = args?["artist"] as? String
      self.fetchArtwork(
        id: id,
        size: size,
        title: title,
        artist: artist,
        result: result
      )

    case "addToPlaylist":
      guard let args = call.arguments as? [String: Any] else {
        result(false); return
      }
      Task { await self.addToPlaylist(args: args, result: result) }

    case "playPreview":
      guard
        let args      = call.arguments as? [String: Any],
        let urlString = args["url"]    as? String,
        let url       = URL(string: urlString)
      else { result(nil); return }
      playPreview(url: url, result: result)

    case "stopPreview":
      stopPreview(result: result)

    case "playLocal":
      guard
        let args = call.arguments as? [String: Any],
        let idString = args["id"] as? String
      else { result(false); return }
      playLocal(idString: idString, result: result)

    case "stopLocal":
      stopLocal(result: result)

    case "pauseLocal":
      pauseLocal(result: result)

    case "resumeLocal":
      resumeLocal(result: result)

    case "playSong":
      guard
        let args = call.arguments as? [String: Any],
        let title = args["title"] as? String,
        let artist = args["artist"] as? String
      else { result(false); return }
      playSong(title: title, artist: artist, result: result)

    case "stopSong":
      stopSong(result: result)

    case "pauseSong":
      pauseSong(result: result)

    case "resumeSong":
      resumeSong(result: result)

    case "playbackState":
      playbackState(result: result)

    case "seekPlayback":
      let args = call.arguments as? [String: Any]
      let seconds = args?["seconds"] as? Double ?? 0
      seekPlayback(seconds: seconds, result: result)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Authorization

  private func requestAuthorization(result: @escaping FlutterResult) async {
    let status = await MusicAuthorization.request()
    result(status.flutterString)
  }

  // MARK: - Full library fetch (paginated)
  //
  // MusicLibraryRequest returns a MusicItemCollection whose nextBatch(limit:)
  // fetches subsequent pages. We drain that cursor into one collection and cap
  // the page count. Dart receives a flat array of all tracks.

  @available(iOS 16.0, *)
  private func startFetchLibraryPreview(limit: Int, result: @escaping FlutterResult) {
    Task { await self.fetchLibraryPreview(limit: limit, result: result) }
  }

  @available(iOS 16.0, *)
  private func fetchLibraryPreview(limit: Int, result: @escaping FlutterResult) async {
    guard MusicAuthorization.currentStatus == .authorized else {
      result(FlutterError(
        code:    "UNAUTHORIZED",
        message: "MusicKit not authorized",
        details: nil
      ))
      return
    }

    do {
      var request = MusicLibraryRequest<Song>()
      request.limit = max(1, min(limit, 500))
      // Recent plays are the most useful first page for the sleeve. The full
      // paginated sync still fills the rest of the library afterwards.
      request.sort(by: \.lastPlayedDate, ascending: false)
      let response = try await request.response()
      let mapped = response.items.map { mapSong($0) }
      result(Array(mapped))
    } catch {
      result(FlutterError(
        code:    "FETCH_FAILED",
        message: error.localizedDescription,
        details: nil
      ))
    }
  }

  @available(iOS 16.0, *)
  private func startFetchLibrary(result: @escaping FlutterResult) {
    Task { await self.fetchLibrary(result: result) }
  }

  @available(iOS 16.0, *)
  private func fetchLibrary(result: @escaping FlutterResult) async {
    guard MusicAuthorization.currentStatus == .authorized else {
      result(FlutterError(
        code:    "UNAUTHORIZED",
        message: "MusicKit not authorized",
        details: nil
      ))
      return
    }

    do {
      var allTracks: [MusicItemID: Song] = [:]
      var request           = MusicLibraryRequest<Song>()
      request.limit         = 500

      // MusicLibraryResponse exposes the first collection; MusicItemCollection
      // owns the cursor and nextBatch(limit:) is the pagination API. Cap the
      // pages so a broken cursor cannot keep a sync alive forever.
      let response = try await request.response()
      var items = response.items
      var pageCount = 0
      while items.hasNextBatch, pageCount < 100 {
        if let next = try await items.nextBatch(limit: 500) {
          items += next
        } else {
          break
        }
        pageCount += 1
      }
      for song in items {
        allTracks[song.id] = song
      }

      let mapped = allTracks.values.map { mapSong($0) }
      result(Array(mapped))

    } catch {
      result(FlutterError(
        code:    "FETCH_FAILED",
        message: error.localizedDescription,
        details: nil
      ))
    }
  }

  // MARK: - Downloaded-only fetch (MPMediaQuery, no network required)
  //
  // MusicKit does not expose an isDownloaded property on Song (as of iOS 17).
  // MPMediaQuery.songs() with MPMediaItemPropertyIsCloudItem == false
  // is the correct, stable approach — it has been available since iOS 4
  // and is the same technique Apple's own apps use.
  //
  // We map MPMediaItem → same dictionary shape as fetchLibrary so Dart
  // can use the same SongModel.from_map path for both.

  private func fetchDownloadedOnly(result: @escaping FlutterResult) {
    let query = MPMediaQuery.songs()

    // Filter: isCloudItem == false means the audio file is on-device
    let localFilter = MPMediaPropertyPredicate(
      value:    false,
      forProperty: MPMediaItemPropertyIsCloudItem
    )
    query.addFilterPredicate(localFilter)

    let items = query.items ?? []

    // Mapping a large local library is user-data work: keep it off the main
    // thread so the first screen never waits for thousands of rows.
    DispatchQueue.global(qos: .userInitiated).async {
      let mapped: [[String: Any?]] = items.map { item in
        // MPMediaItem has no artwork URL. Hand Dart a stable local reference;
        // fetchArtwork() resolves and caches the image on demand.
        let artworkURL = "mpmedia://\(item.persistentID)"

        // dateAdded is available via value(forProperty:) on iOS 10+
        let dateAdded = item.value(forProperty: MPMediaItemPropertyDateAdded) as? Date
        let dateAddedISO = dateAdded.map { ISO8601DateFormatter().string(from: $0) }

        return [
          "id":            String(item.persistentID),
          "title":         item.title as Any?,
          "artist":        item.artist as Any?,
          "album":         item.albumTitle as Any?,
          "albumArtUrl":   artworkURL as Any?,
          "durationMs":    item.playbackDuration > 0
                             ? Int(item.playbackDuration * 1000) as Any
                             : nil as Any?,
          "previewUrl":    nil as Any?,
          "playCount":     item.playCount as Any,
          "lastPlayedDate":item.lastPlayedDate.map {
                             ISO8601DateFormatter().string(from: $0)
                           } as Any?,
          "dateAdded":     dateAddedISO as Any?,
          "isrc":          nil as Any?,          // MPMediaItem does not expose ISRC
          "sizeBytes":     nil as Any?,
        ]
      }

      DispatchQueue.main.async { result(mapped) }
    }
  }

  // MARK: - Lazy local artwork
  //
  // MPMediaItem artwork is not addressable by URL. The downloaded-only sync
  // stores `mpmedia://<persistentID>` in songs.album_art_url and the visible
  // tile calls this method for the bytes. Only the visible tile pays for the
  // image extraction, so a 4,000-song library does not decode 4,000 covers on
  // first launch.

  private func fetchArtwork(
    id: UInt64,
    size: Int,
    title: String?,
    artist: String?,
    result: @escaping FlutterResult
  ) {
    let targetSize = max(64, min(size, 1024))

    // 1. The downloaded item's own artwork, when the media library is readable.
    if id > 0 {
      let query = MPMediaQuery.songs()
      let filter = MPMediaPropertyPredicate(
        value: NSNumber(value: id),
        forProperty: MPMediaItemPropertyPersistentID,
        comparisonType: .equalTo
      )
      query.addFilterPredicate(filter)

      if let artwork = query.items?.first?.artwork {
        DispatchQueue.global(qos: .userInitiated).async {
          let image = artwork.image(
            at: CGSize(width: targetSize, height: targetSize)
          )
          let data = image?.jpegData(compressionQuality: 0.86)
          DispatchQueue.main.async {
            if let data {
              result(FlutterStandardTypedData(bytes: data))
            } else {
              result(nil)
            }
          }
        }
        return
      }
    }

    // 2. The same album is usually in the Apple Music catalog. Resolve it through
    //    MusicKit so ReMusic can show covers even when the local library did
    //    not expose artwork (or the user only has a streaming library).
    guard let title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      result(nil)
      return
    }

    Task {
      guard let song = await resolveCatalogSong(title: title, artist: artist) else {
        DispatchQueue.main.async { result(nil) }
        return
      }
      guard
        let artwork = song.artwork,
        let url = artwork.url(width: targetSize, height: targetSize)
      else {
        DispatchQueue.main.async { result(nil) }
        return
      }
      // Downloading the same cold cover can fail once before the radio is
      // ready. Retry the bytes before giving up and leaving the sleeve blank.
      for attempt in 0..<2 {
        do {
          let (data, _) = try await URLSession.shared.data(from: url)
          DispatchQueue.main.async {
            result(FlutterStandardTypedData(bytes: data))
          }
          return
        } catch {
          guard attempt < 1 else {
            DispatchQueue.main.async { result(nil) }
            return
          }
          try? await Task.sleep(nanoseconds: 350_000_000)
        }
      }
    }
  }

  private func resolveCatalogSong(title: String, artist: String?) async -> Song? {
    let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanArtist = (artist ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let wantedTitle = cleanTitle.lowercased()
    let wantedArtist = cleanArtist.lowercased()

    // The first catalog lookup after a cold start can fail while MusicKit and
    // its network stack are still warming up. Retry the lookup so the sleeve's
    // first artwork and first play do not become a one-card-only failure.
    for attempt in 0..<3 {
      var request = MusicCatalogSearchRequest(
        term: "\(cleanTitle) \(cleanArtist)",
        types: [Song.self]
      )
      request.limit = 5
      do {
        let response = try await request.response()
        if let exact = response.songs.first(where: {
          let titleMatch = $0.title.lowercased() == wantedTitle
          let artistMatch = wantedArtist.isEmpty || $0.artistName.lowercased().contains(wantedArtist)
          return titleMatch && artistMatch
        }) {
          return exact
        }
        if let first = response.songs.first {
          return first
        }
      } catch {
        // Retried below unless this was the final attempt.
      }
      guard attempt < 2 else { return nil }
      try? await Task.sleep(nanoseconds: UInt64(350_000_000 * (attempt + 1)))
    }
    return nil
  }

  // MARK: - Full-song playback through the user's Apple Music account

  private func playSong(title: String, artist: String, result: @escaping FlutterResult) {
    Task { @MainActor in
      guard MusicAuthorization.currentStatus == .authorized else {
        result(false)
        return
      }
      guard let song = await resolveCatalogSong(title: title, artist: artist) else {
        result(false)
        return
      }
      for attempt in 0..<2 {
        do {
          ApplicationMusicPlayer.shared.queue = [song]
          try await ApplicationMusicPlayer.shared.play()
          activeEngine = .musicKit
          result(true)
          return
        } catch {
          guard attempt < 1 else {
            result(false)
            return
          }
          try? await Task.sleep(nanoseconds: 350_000_000)
        }
      }
    }
  }

  private func stopSong(result: @escaping FlutterResult) {
    if activeEngine == .musicKit {
      ApplicationMusicPlayer.shared.stop()
      activeEngine = .none
    }
    result(nil)
  }

  private func pauseSong(result: @escaping FlutterResult) {
    ApplicationMusicPlayer.shared.pause()
    result(nil)
  }

  private func resumeSong(result: @escaping FlutterResult) {
    Task { @MainActor in
      do {
        try await ApplicationMusicPlayer.shared.play()
        activeEngine = .musicKit
        result(true)
      } catch {
        result(false)
      }
    }
  }

  // MARK: - Playback state and seeking

  private func musicKitStatusName(_ status: MusicKit.MusicPlayer.PlaybackStatus) -> String {
    switch status {
    case .playing: return "playing"
    case .paused: return "paused"
    case .stopped: return "stopped"
    case .interrupted: return "interrupted"
    case .seekingForward: return "seekingForward"
    case .seekingBackward: return "seekingBackward"
    @unknown default: return "unknown"
    }
  }

  private func localStatusName(_ state: MPMusicPlaybackState) -> String {
    switch state {
    case .playing: return "playing"
    case .paused: return "paused"
    case .stopped: return "stopped"
    case .interrupted: return "interrupted"
    case .seekingForward: return "seekingForward"
    case .seekingBackward: return "seekingBackward"
    @unknown default: return "unknown"
    }
  }

  private func playbackState(result: @escaping FlutterResult) {
    switch activeEngine {
    case .musicKit:
      let player = ApplicationMusicPlayer.shared
      let rawTime = player.playbackTime
      let position = rawTime.isFinite ? max(0, rawTime) : 0
      let status = musicKitStatusName(player.state.playbackStatus)
      result([
        "engine": "musicKit",
        "position": position,
        "duration": 0.0,
        "status": status,
        "isPlaying": status == "playing",
      ])
    case .local:
      let position = libraryPlayer?.currentPlaybackTime ?? 0
      let duration = libraryPlayer?.nowPlayingItem?.playbackDuration ?? 0
      let status = localStatusName(libraryPlayer?.playbackState ?? .stopped)
      result([
        "engine": "local",
        "position": position.isFinite ? max(0, position) : 0,
        "duration": duration.isFinite ? max(0, duration) : 0,
        "status": status,
        "isPlaying": status == "playing",
      ])
    case .none:
      result([
        "engine": "none",
        "position": 0.0,
        "duration": 0.0,
        "status": "stopped",
        "isPlaying": false,
      ])
    }
  }

  private func seekPlayback(seconds: Double, result: @escaping FlutterResult) {
    let target = max(0, seconds.isFinite ? seconds : 0)
    switch activeEngine {
    case .musicKit:
      ApplicationMusicPlayer.shared.playbackTime = target
      result(true)
    case .local:
      guard let player = libraryPlayer else { result(false); return }
      player.currentPlaybackTime = target
      result(true)
    case .none:
      result(false)
    }
  }

  // MARK: - Add to playlist
  //
  // Strategy:
  //   1. Fetch existing user playlists
  //   2. If a playlist with playlistName already exists, use it
  //   3. Otherwise create a new one via MusicLibrary.shared.createPlaylist(...)
  //   4. Add the track using MusicLibrary.shared.add(_:to:)
  //
  // MutablePlaylist / MusicLibrary.shared.add(_:to:) requires iOS 16+.
  // On iOS 15 we return false gracefully — the deletion is already
  // recorded locally in SQLite.

  private func addToPlaylist(
    args:   [String: Any],
    result: @escaping FlutterResult
  ) async {
    guard
      let trackId      = args["trackId"]      as? String,
      let playlistName = args["playlistName"] as? String
    else { result(false); return }

    let description = args["playlistDescription"] as? String ?? ""

    guard MusicAuthorization.currentStatus == .authorized else {
      result(false); return
    }

    if #available(iOS 16.0, *) {
      do {
        // 1. Find the track in the library by its MusicKit ID
        var trackRequest = MusicLibraryRequest<Song>()
        let trackResponse = try await trackRequest.response()
        guard let song = trackResponse.items.first(where: {
          $0.id.rawValue == trackId
        }) else {
          result(false); return
        }

        // 2. Find or create the playlist
        var playlistRequest = MusicLibraryRequest<Playlist>()
        let playlists       = try await playlistRequest.response()
        let targetPlaylist: Playlist

        if let existing = playlists.items.first(where: { $0.name == playlistName }) {
          targetPlaylist = existing
        } else {
          targetPlaylist = try await MusicLibrary.shared.createPlaylist(
            name:             playlistName,
            description:      description,
            authorDisplayName: nil
          )
        }

        // 3. Add song to the playlist
        try await MusicLibrary.shared.add(song, to: targetPlaylist)
        result(true)

      } catch {
        result(false)
      }
    } else {
      // iOS 15: playlist mutation not available — return false gracefully
      result(false)
    }
  }

  // MARK: - Preview playback (AVPlayer)

  private func playPreview(url: URL, result: @escaping FlutterResult) {
    stopLocalInternal()
    previewPlayer?.pause()
    previewPlayer = AVPlayer(url: url)
    previewPlayer?.play()
    result(nil)
  }

  private func stopPreview(result: @escaping FlutterResult) {
    previewPlayer?.pause()
    previewPlayer = nil
    stopLocalInternal()
    result(nil)
  }

  // MARK: - Downloaded-library playback
  //
  // Downloaded Apple Music items in MPMediaQuery carry no preview URL, and
  // their protected assets cannot be handed to AVPlayer. MPMusicPlayerController
  // plays the user's own downloaded media-library item with their Apple Music
  // entitlement, inside this app, so the sleeve can autoplay on the offline path
  // as well as the streaming preview path.

  private func playLocal(idString: String, result: @escaping FlutterResult) {
    guard let id = UInt64(idString) else { result(false); return }
    stopLocalInternal()

    let query = MPMediaQuery.songs()
    query.addFilterPredicate(MPMediaPropertyPredicate(
      value: NSNumber(value: id),
      forProperty: MPMediaItemPropertyPersistentID,
      comparisonType: .equalTo
    ))
    guard let item = query.items?.first else {
      result(false)
      return
    }

    let player = MPMusicPlayerController.applicationMusicPlayer
    player.setQueue(with: MPMediaItemCollection(items: [item]))
    libraryPlayer = player
    player.play()
    activeEngine = .local
    result(true)
  }

  private func stopLocalInternal() {
    libraryPlayer?.stop()
    libraryPlayer = nil
    if activeEngine == .local {
      activeEngine = .none
    }
  }

  private func stopLocal(result: @escaping FlutterResult) {
    stopLocalInternal()
    result(nil)
  }

  private func pauseLocal(result: @escaping FlutterResult) {
    guard let player = libraryPlayer else { result(false); return }
    player.pause()
    result(true)
  }

  private func resumeLocal(result: @escaping FlutterResult) {
    guard let player = libraryPlayer else { result(false); return }
    player.play()
    result(true)
  }

  // MARK: - Helpers

  /// Maps a MusicKit Song to the flat dictionary Dart expects.
  /// Shape must match _map_track() in apple_music_service.dart exactly.
  @available(iOS 16.0, *)
  private func mapSong(_ song: Song) -> [String: Any?] {
    return [
      "id":            song.id.rawValue,
      "title":         song.title,
      "artist":        song.artistName,
      "album":         song.albumTitle as Any?,
      "albumArtUrl":   song.artwork?.url(width: 640, height: 640)?.absoluteString as Any?,
      "durationMs":    song.duration.map { Int($0 * 1000) } as Any?,
      "previewUrl":    song.previewAssets?.first?.url?.absoluteString as Any?,
      "playCount":     song.playCount ?? 0 as Any,
      "lastPlayedDate":song.lastPlayedDate.map {
                         ISO8601DateFormatter().string(from: $0)
                       } as Any?,
      "dateAdded":     song.libraryAddedDate.map {
                         ISO8601DateFormatter().string(from: $0)
                       } as Any?,
      // song.isrc is available on iOS 15.2+ via MusicKit
      "isrc":          song.isrc as Any?,
      "sizeBytes":     nil as Any?,              // MusicKit does not expose file size
    ]
  }
}

// MARK: - MusicAuthorization.Status extension

@available(iOS 15.0, *)
private extension MusicAuthorization.Status {
  /// Converts to the string values that apple_music_service.dart expects.
  var flutterString: String {
    switch self {
    case .authorized:    return "authorized"
    case .denied:        return "denied"
    case .restricted:    return "restricted"
    case .notDetermined: return "notDetermined"
    @unknown default:    return "notDetermined"
    }
  }
}