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
    /// 작은 그림을 읽은 순서.
    @ObservationIgnored private var order: [Int64] = []
    @ObservationIgnored private var loadingPreview: Task<Void, Never>?

    /// 빨리 지나가는 줄의 그림은 읽지 않는다. 치는 동안 목록이 바뀔 때마다 열 장씩 읽게 되기 때문이다.
    func thumbnail(for shot: Shot) async {
        try? await Task.sleep(for: .milliseconds(30))
        guard !Task.isCancelled else { return }
        // 다시 보이는 줄의 그림은 가장 늦게 버린다.
        if let place = order.firstIndex(of: shot.id) { order.append(order.remove(at: place)) }
        guard requested.insert(shot.id).inserted else { return }
        guard let image = await Self.load(shot.url, longestSide: 192) else { return }
        thumbnails[shot.id] = image
        order.append(shot.id)
        // 오래전에 지나간 것부터 버린다. 한꺼번에 비우면 지금 보이는 줄의 그림까지 사라지고, 그 줄은 다시 읽지 않는다.
        if order.count > 400 {
            for id in order.prefix(200) { thumbnails[id] = nil; requested.remove(id) }
            order.removeFirst(200)
        }
    }

    /// 화살표를 누르고 있으면 지나가는 이미지는 읽지 않는다.
    func showPreview(of shot: Shot) {
        loadingPreview?.cancel()
        guard preview?.shot != shot.id else { return }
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
        order = []
    }

    /// 네트워크 디스크가 대답하지 않으면 읽다가 오래 멈춘다. Swift가 함께 쓰는 몇 안 되는 스레드를 붙잡으면 검색까지 멈추므로 따로 읽는다.
    private static let queue = DispatchQueue(label: "screenshot-search.images", qos: .userInitiated, attributes: .concurrent)

    private static func load(_ url: URL, longestSide: Int) async -> CGImage? {
        await withCheckedContinuation { done in queue.async { done.resume(returning: read(url, longestSide: longestSide)) } }
    }

    private nonisolated static func read(_ url: URL, longestSide: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide,
            kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary)
    }
}
