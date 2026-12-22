import MusicKit
import MediaPlayer
import AVFoundation
import Flutter

// MusicKitBridge — Flutter Method Channel for MusicKit integration.
//
// Channel name: com.remusic.music/musickit
//
// Methods:
//   requestAuthorization    → String (authorized|denied|restricted|notDetermined)
//   getAuthorizationStatus  → String
//   fetchLibrary            → [[String: Any?]] — paginated, all tracks
//   fetchDownloadedOnly     → [[String: Any?]] — MPMediaQuery, offline-safe
//   addToPlaylist           → Bool
//   playPreview             → void
//   stopPreview             → void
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

    case "fetchDownloadedOnly":
      self.fetchDownloadedOnly(result: result)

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

    guard let items = query.items else {
      result([])
      return
    }

    let mapped: [[String: Any?]] = items.map { item in
      let artworkURL: String? = {
        // MPMediaItem artwork is not a URL — we return nil and let Dart
        // fall back to a MusicKit artwork URL lookup by title/artist if needed.
        return nil
      }()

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

    result(mapped)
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
    previewPlayer?.pause()
    previewPlayer = AVPlayer(url: url)
    previewPlayer?.play()
    result(nil)
  }

  private func stopPreview(result: @escaping FlutterResult) {
    previewPlayer?.pause()
    previewPlayer = nil
    result(nil)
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
      "albumArtUrl":   song.artwork?.url(width: 400, height: 400)?.absoluteString as Any?,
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