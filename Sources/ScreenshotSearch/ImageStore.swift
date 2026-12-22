import CoreGraphics
import Foundation
import ImageIO
import Observation
import ShotCore

/// 목록의 작은 그림과 미리보기를 뒤에서 읽어 온다.
@Observable @MainActor final class ImageStore {
    private(set) var thumbnails: [Int64: CGImage] = [:]
    private(set) var preview: (shot: Int64, image: CGImage)?
    @ObservationIgnored private var requested: Set<Int64> = []
    @ObservationIgnored private var loadingPreview: Task<Void, Never>?

    /// 빨리 지나가는 줄의 그림은 읽지 않는다. 치는 동안 목록이 바뀔 때마다 열 장씩 읽게 되기 때문이다.
    func thumbnail(for shot: Shot) async {
        try? await Task.sleep(for: .milliseconds(30))
        guard !Task.isCancelled, requested.insert(shot.id).inserted else { return }
        guard let image = await Self.load(shot.url, longestSide: 192) else { return }
        if thumbnails.count > 400 { thumbnails = [:]; requested = [shot.id] }
        thumbnails[shot.id] = image
    }

    /// 화살표를 누르고 있으면 지나가는 이미지는 읽지 않는다.
    func showPreview(of shot: Shot) {
        guard preview?.shot != shot.id else { return }
        loadingPreview?.cancel()
        loadingPreview = Task {
            try? await Task.sleep(for: .milliseconds(30))
            guard !Task.isCancelled, let image = await Self.load(shot.url, longestSide: 1600), !Task.isCancelled else { return }
            preview = (shot.id, image)
        }
    }

    func clearPreview() {
        loadingPreview?.cancel()
        preview = nil
    }

    /// 창을 닫으면 메모리를 돌려준다.
    func clear() {
        clearPreview()
        thumbnails = [:]
        requested = []
    }

    @concurrent private static func load(_ url: URL, longestSide: Int) async -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide,
            kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary)
    }
}
