import Testing

@testable import ExploreRL

@MainActor
struct PPOSettingsTests {
    @Test func settingsGymnazoRejectsAreAdjusted() {
        var settings = PPOHyperparameters()
        settings.batchSize = 1
        settings.normalizeAdvantage = true
        settings.clipRangeVfEnabled = true
        settings.clipRangeVf = 0
        settings.targetKLEnabled = true
        settings.targetKL = 0
        settings.useSDE = true
        settings.sdeSampleFreq = 0

        let result = TrainViewModel().sanitizedPPOHyperparameters(settings)

        #expect(result.batchSize == 2)
        #expect(!result.clipRangeVfEnabled)
        #expect(!result.targetKLEnabled)
        #expect(result.sdeSampleFreq == -1)
    }

    @Test func validSettingsStayAsEntered() {
        var settings = PPOHyperparameters()
        settings.batchSize = 1
        settings.normalizeAdvantage = false
        settings.targetKLEnabled = true
        settings.targetKL = 0.02

        let result = TrainViewModel().sanitizedPPOHyperparameters(settings)

        #expect(result.batchSize == 1)
        #expect(result.targetKLEnabled)
        #expect(result.targetKL == 0.02)
    }
}
