import CoreGraphics
import ImageIO
import XCTest
@testable import PokeTokenBar

final class LateGenerationsTests: XCTestCase {
    func testEverySpeciesFromKalosToPaldeaHasAnAnimatedStrip() {
        let ids = Set(LateGenerationSprites.strips.keys)
        XCTAssertEqual(ids, Set(LateGenerationSprites.firstSpeciesID...PokemonAssets.animatedSpeciesIDs.upperBound))
        for (id, strip) in LateGenerationSprites.strips {
            XCTAssertEqual(strip.files.count, 4, "#\(id)")
            XCTAssertEqual(strip.showdown.count, 4, "#\(id)")
            XCTAssertGreaterThanOrEqual(strip.delays.front, 0.09, "#\(id)")
            XCTAssertGreaterThanOrEqual(strip.delays.back, 0.09, "#\(id)")
        }
    }

    func testGenerationFiveKeepsThePokeAPIGifs() {
        XCTAssertNil(LateGenerationSprites.strip(speciesID: 649))
        XCTAssertTrue(PokemonAssets.hasAnimatedSprite(speciesID: 649))
        XCTAssertTrue(PokemonAssets.hasAnimatedSprite(speciesID: 1025))
        XCTAssertFalse(PokemonAssets.hasAnimatedSprite(speciesID: 1026))
    }

    func testStripURLsArePinnedAndEncodeTheFolderSpace() {
        let urls = LateGenerationSprites.stripURLs("Front shiny/CHESPIN.png").map(\.absoluteString)
        XCTAssertEqual(urls, [
            "https://cdn.jsdelivr.net/gh/rh-hideout-chinese/pokemon-engine@\(LateGenerationSprites.commit)/Graphics/Pokemon/Front%20shiny/CHESPIN.png",
            "https://raw.githubusercontent.com/rh-hideout-chinese/pokemon-engine/\(LateGenerationSprites.commit)/Graphics/Pokemon/Front%20shiny/CHESPIN.png",
        ])
    }

    func testVariantOrderMatchesTheTable() {
        XCTAssertEqual(LateGenerationSprites.variant(shiny: false, back: false), 0)
        XCTAssertEqual(LateGenerationSprites.variant(shiny: true, back: false), 1)
        XCTAssertEqual(LateGenerationSprites.variant(shiny: false, back: true), 2)
        XCTAssertEqual(LateGenerationSprites.variant(shiny: true, back: true), 3)
    }

    func testAStripBecomesALoopingGifCroppedToWhatEveryFrameShows() throws {
        let strip = try XCTUnwrap(Self.png(Self.strip(side: 10, boxes: [CGRect(x: 2, y: 3, width: 3, height: 4),
                                                                         CGRect(x: 4, y: 1, width: 2, height: 2)])))
        let gif = try XCTUnwrap(StripAnimation.gif(fromStrip: strip, delay: 0.135))
        let frames = GIFDecoder.frames(from: gif)
        XCTAssertEqual(frames.count, 2)
        for frame in frames {
            XCTAssertEqual(frame.image.size, CGSize(width: 4, height: 6))
            XCTAssertEqual(frame.delay, 0.135, accuracy: 0.011)
        }
        let source = try XCTUnwrap(CGImageSourceCreateWithData(gif as CFData, nil))
        let first = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        XCTAssertNotNil(StripAnimation.opaqueBox(first))
        XCTAssertNotEqual(StripAnimation.opaqueBox(first)?.size, CGSize(width: 4, height: 6), "transparency survives the GIF")
    }

    func testAStillStripIsNotAnAnimation() throws {
        let still = try XCTUnwrap(Self.png(Self.strip(side: 10, boxes: [CGRect(x: 2, y: 2, width: 4, height: 4)])))
        XCTAssertNil(StripAnimation.gif(fromStrip: still, delay: 0.09))
    }

    func testDownloadFallsBackToRawGitHubAndReportsMissingOnlyOnEvery404() async throws {
        let strip = try XCTUnwrap(Self.png(Self.strip(side: 8, boxes: [CGRect(x: 1, y: 1, width: 2, height: 2),
                                                                        CGRect(x: 3, y: 3, width: 2, height: 2)])))
        var requested: [String] = []
        let fromRaw = await LateGenerationSprites.download(speciesID: 650, shiny: false, back: false) { url in
            requested.append(url.host() ?? "")
            return url.host() == "raw.githubusercontent.com" ? (strip, 200) : (Data(), 503)
        }
        guard case .gif = fromRaw else { return XCTFail("expected a GIF, got \(fromRaw)") }
        XCTAssertEqual(requested, ["cdn.jsdelivr.net", "raw.githubusercontent.com"])
        let missing = await LateGenerationSprites.download(speciesID: 650, shiny: false, back: true) { _ in (Data(), 404) }
        XCTAssertEqual(missing, .missing)
        let offline = await LateGenerationSprites.download(speciesID: 650, shiny: false, back: true) { _ in nil }
        XCTAssertEqual(offline, .failed)
        let flaky = await LateGenerationSprites.download(speciesID: 650, shiny: false, back: true) { url in
            url.host() == "cdn.jsdelivr.net" ? (Data(), 404) : nil
        }
        XCTAssertEqual(flaky, .failed)
    }

    func testXerneasFrontComesFromShowdownAndItsStillBackIsMissing() async throws {
        let gif = Data([0x47, 0x49, 0x46])
        var requested: [URL] = []
        let front = await LateGenerationSprites.download(speciesID: 716, shiny: true, back: false) { url in
            requested.append(url)
            return (gif, 200)
        }
        XCTAssertEqual(front, .gif(gif))
        XCTAssertEqual(requested.map(\.absoluteString), ["https://play.pokemonshowdown.com/sprites/gen5ani-shiny/xerneas.gif"])
        let still = try XCTUnwrap(Self.png(Self.strip(side: 8, boxes: [CGRect(x: 1, y: 1, width: 2, height: 2)])))
        let back = await LateGenerationSprites.download(speciesID: 716, shiny: false, back: true) { _ in (still, 200) }
        XCTAssertEqual(back, .missing)
    }

    func testAGraduateWhoseChainWasCutEvolvesKeepingItsProfile() {
        let profile = PokemonProfile.generate(seed: 7, instanceID: "b")
        let bisharp = DexEntry(id: "b", baseID: 624, finalID: 625, chainOrder: [624, 625], rarity: .uncommon,
                               caughtAt: Date(timeIntervalSince1970: 1), isShiny: true, profile: profile)
        let kingambit = GraduateEvolution.evolved(bisharp)
        XCTAssertEqual(kingambit.finalID, 983)
        XCTAssertEqual(kingambit.chainOrder, [624, 625, 983])
        XCTAssertEqual(kingambit.rarity, .uncommon)
        XCTAssertTrue(kingambit.isShiny)
        XCTAssertEqual(kingambit.profile, profile)
        XCTAssertTrue(kingambit.needsNamesRefresh, "the new species name is fetched like any missing name")
        XCTAssertEqual(GraduateEvolution.evolved(kingambit).finalID, 983, "migrating twice changes nothing")
    }

    func testOnlyGraduatesAtTheEndOfTheirSavedChainEvolve() {
        let released = DexEntry(baseID: 56, finalID: 57, chainOrder: [56, 57], rarity: .common, caughtAt: nil,
                                releasedAt: Date(timeIntervalSince1970: 1))
        XCTAssertEqual(GraduateEvolution.evolved(released).finalID, 57)
        let scizor = DexEntry(baseID: 123, finalID: 212, chainOrder: [123, 212], rarity: .rare, caughtAt: nil)
        XCTAssertEqual(GraduateEvolution.evolved(scizor).finalID, 212)
        let odd = DexEntry(baseID: 56, finalID: 57, chainOrder: [56], rarity: .common, caughtAt: nil)
        XCTAssertEqual(GraduateEvolution.evolved(odd).finalID, 57)
    }

    func testEveryLaterFinalIsAnAnimatedLateSpecies() {
        for (before, after) in GraduateEvolution.laterFinals {
            XCTAssertLessThan(before, LateGenerationSprites.firstSpeciesID)
            XCTAssertNotNil(LateGenerationSprites.strip(speciesID: after), "#\(before) → #\(after)")
        }
        XCTAssertEqual(GraduateEvolution.laterFinals.count, 12)
    }

    func testLoadingASaveEvolvesGraduatesAndCountsTheNewFinal() {
        var state = CompanionState()
        state.dex = [DexEntry(baseID: 56, finalID: 57, chainOrder: [56, 57], rarity: .common, caughtAt: nil),
                     DexEntry(baseID: 1, finalID: 3, chainOrder: [1, 2, 3], rarity: .common, caughtAt: nil)]
        state.collectedFinals = ["56:57", "1:3"]
        let loaded = SaveTransfer.sanitized(state)
        XCTAssertEqual(loaded.dex.map(\.finalID), [979, 3])
        XCTAssertEqual(loaded.collectedFinals, ["56:57", "56:979", "1:3"])
        XCTAssertEqual(SaveTransfer.sanitized(loaded).dex.map(\.finalID), [979, 3])
    }

    private static func strip(side: Int, boxes: [CGRect]) -> CGImage? {
        let context = CGContext(data: nil, width: side * boxes.count, height: side, bitsPerComponent: 8,
                                bytesPerRow: side * boxes.count * 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.setFillColor(CGColor(red: 0.8, green: 0.2, blue: 0.1, alpha: 1))
        for (index, box) in boxes.enumerated() {
            context?.fill(box.offsetBy(dx: CGFloat(index * side), dy: CGFloat(side) - box.maxY - box.minY))
        }
        return context?.makeImage()
    }

    private static func png(_ image: CGImage?) -> Data? {
        guard let image else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, "public.png" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }
}
